import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/account.dart';
import '../models/admin_cargo.dart';
import '../models/cargo.dart';
import '../utils/cargo_rules.dart';
import '../utils/validators.dart';
import 'local_database.dart';

abstract class CargoRepository {
  Future<List<Cargo>> listMine(String ownerId);
  Future<void> save(
    String ownerId,
    String trackCode,
    String description, {
    Cargo? cargo,
  });
  Future<void> delete(Cargo cargo, String ownerId);
  Future<List<AdminCargo>> listForAdmin();
  Future<int> getTariff();
  Future<void> setWeight(
    String cargoId,
    double weightKg, {
    required int expectedTariff,
  });
  Future<void> advance(String cargoId, CargoStatus nextStatus);
}

class CargoFailure implements Exception {
  const CargoFailure(this.message);

  final String message;
}

class FirebaseCargoRepository implements CargoRepository {
  FirebaseCargoRepository(this._firestore, this._local);

  final FirebaseFirestore _firestore;
  final LocalDatabase _local;

  CollectionReference<Map<String, dynamic>> get _cargos =>
      _firestore.collection('cargos');
  CollectionReference<Map<String, dynamic>> get _codes =>
      _firestore.collection('trackCodes');
  DocumentReference<Map<String, dynamic>> get _tariffDoc =>
      _firestore.collection('settings').doc('tariff');

  @override
  Future<List<Cargo>> listMine(String ownerId) async {
    final result = await _cargos
        .where('ownerId', isEqualTo: ownerId)
        .get(const GetOptions(source: Source.server));
    final cargos =
        result.docs.map((doc) => _decode(doc.id, doc.data())).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _local.replaceCargoSnapshot(cargos);
    return cargos;
  }

  Cargo _decode(String id, Map<String, dynamic> data) {
    final dates = data['history'] as Map<String, dynamic>;
    return Cargo(
      id: id,
      ownerId: data['ownerId'] as String,
      trackCode: data['trackCode'] as String,
      description: data['description'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      status: CargoStatus.values.byName(data['status'] as String),
      weightKg: (data['weightKg'] as num?)?.toDouble(),
      price: data['price'] as int?,
      history: {
        for (final entry in dates.entries)
          CargoStatus.values.byName(entry.key): (entry.value as Timestamp)
              .toDate(),
      },
    );
  }

  @override
  Future<List<AdminCargo>> listForAdmin() async {
    const server = GetOptions(source: Source.server);
    final cargoDocs = await _cargos.get(server);
    final ownerDocs = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'user')
        .get(server);
    final owners = <String, Account>{};
    for (final doc in ownerDocs.docs) {
      final data = doc.data();
      owners[doc.id] = Account(
        id: doc.id,
        name: data['name'] as String,
        phone: data['phone'] as String,
        role: AccountRole.user,
      );
    }
    final cargos =
        cargoDocs.docs.map((doc) => _decode(doc.id, doc.data())).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final entries = <AdminCargo>[];
    for (final cargo in cargos) {
      final owner = owners[cargo.ownerId];
      if (owner == null) {
        throw const CargoFailure(
          'Ачааны эзний мэдээлэл олдсонгүй. Жагсаалтаа шинэчилнэ үү.',
        );
      }
      entries.add(AdminCargo(cargo: cargo, owner: owner));
    }
    // Эхлээд эзэмшигчдийг хадгалж, дараа нь ачаа ба түүхийг хамт шинэчилнэ.
    for (final owner in entries.map((entry) => entry.owner).toSet()) {
      await _local.saveAccount(owner);
    }
    await _local.replaceCargoSnapshot(cargos);
    return entries;
  }

  int _readTariff(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final digit = snapshot.data()?['studentLastDigit'];
    if (digit is! int || digit < 0 || digit > 9) {
      throw const CargoFailure(
        'Firestore-д оюутны кодын сүүлийн цифрийг тохируулна уу.',
      );
    }
    return tariffForStudentCode(digit.toString());
  }

  @override
  Future<int> getTariff() async => _readTariff(
    await _tariffDoc.get(const GetOptions(source: Source.server)),
  );

  @override
  Future<void> setWeight(
    String cargoId,
    double weightKg, {
    required int expectedTariff,
  }) async {
    if (!isValidWeight(weightKg)) {
      throw const CargoFailure('Жин 0-ээс их, 1000 кг хүртэл байна.');
    }
    final ref = _cargos.doc(cargoId);
    await _firestore.runTransaction((transaction) async {
      final current = await _readCargo(transaction, ref);
      if (!canSetWeight(current.status)) {
        throw const CargoFailure(
          'Жинг зөвхөн агуулахад ирсэн ачаанд бүртгэнэ.',
        );
      }
      final tariff = _readTariff(await transaction.get(_tariffDoc));
      if (tariff != expectedTariff) {
        throw const CargoFailure(
          'Тариф өөрчлөгдсөн байна. Тарифыг дахин уншуулна уу.',
        );
      }
      transaction.update(ref, {
        'weightKg': weightKg,
        'price': calculatePrice(weightKg, tariff),
      });
    });
  }

  @override
  Future<void> advance(String cargoId, CargoStatus nextStatus) {
    final ref = _cargos.doc(cargoId);
    return _firestore.runTransaction((transaction) async {
      final current = await _readCargo(transaction, ref);
      if (!canAdvance(current, nextStatus)) {
        throw const CargoFailure(
          'Дараагийн төлөв рүү шилжих боломжгүй. Жин болон одоогийн төлөвийг шалгана уу.',
        );
      }
      transaction.update(ref, {
        'status': nextStatus.name,
        'history.${nextStatus.name}': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> save(
    String ownerId,
    String trackCode,
    String description, {
    Cargo? cargo,
  }) async {
    final invalidCode = validateTrackCode(trackCode);
    if (invalidCode != null) throw CargoFailure(invalidCode);
    final code = normalizeTrackCode(trackCode);
    final text = description.trim();
    if (text.isEmpty || text.runes.length > 500) {
      throw const CargoFailure('Тайлбараа 1–500 тэмдэгтэд багтааж бичнэ үү.');
    }
    final ref = cargo == null ? _cargos.doc() : _cargos.doc(cargo.id);
    await _firestore.runTransaction((transaction) async {
      final current = cargo == null
          ? null
          : await _readEditable(transaction, ref, ownerId);
      final previousCode = current?.trackCode;
      final codeRef = _codes.doc(code);
      if (code != previousCode) {
        if ((await transaction.get(codeRef)).exists) {
          throw const CargoFailure('Энэ трак код бүртгэлтэй байна.');
        }
        if (previousCode != null) transaction.delete(_codes.doc(previousCode));
        transaction.set(codeRef, {'cargoId': ref.id});
      }
      if (current == null) {
        final now = FieldValue.serverTimestamp();
        transaction.set(ref, {
          'ownerId': ownerId,
          'trackCode': code,
          'description': text,
          'weightKg': null,
          'price': null,
          'status': CargoStatus.registered.name,
          'createdAt': now,
          'history': {CargoStatus.registered.name: now},
        });
      } else {
        transaction.update(ref, {'trackCode': code, 'description': text});
      }
    });
  }

  Future<Cargo> _readEditable(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> ref,
    String ownerId,
  ) async {
    final current = await _readCargo(transaction, ref);
    if (!canEditCargo(current, ownerId)) {
      throw const CargoFailure(
        'Зөвхөн бүртгүүлсэн төлөвтэй ачаагаа өөрчлөх боломжтой.',
      );
    }
    return current;
  }

  Future<Cargo> _readCargo(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    final snapshot = await transaction.get(ref);
    final data = snapshot.data();
    if (data == null) throw const CargoFailure('Ачаа олдсонгүй.');
    return _decode(snapshot.id, data);
  }

  @override
  Future<void> delete(Cargo cargo, String ownerId) async {
    final ref = _cargos.doc(cargo.id);
    await _firestore.runTransaction((transaction) async {
      final current = await _readEditable(transaction, ref, ownerId);
      transaction.delete(_codes.doc(current.trackCode));
      transaction.delete(ref);
    });
  }
}
