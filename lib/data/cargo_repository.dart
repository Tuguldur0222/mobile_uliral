import 'package:cloud_firestore/cloud_firestore.dart';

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
    final snapshot = await transaction.get(ref);
    final data = snapshot.data();
    if (data == null) throw const CargoFailure('Ачаа олдсонгүй.');
    final current = _decode(snapshot.id, data);
    if (!canEditCargo(current, ownerId)) {
      throw const CargoFailure(
        'Зөвхөн бүртгүүлсэн төлөвтэй ачаагаа өөрчлөх боломжтой.',
      );
    }
    return current;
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
