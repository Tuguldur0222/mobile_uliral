import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minii_cargo/data/auth_repository.dart';
import 'package:minii_cargo/data/cargo_repository.dart';
import 'package:minii_cargo/main.dart';
import 'package:minii_cargo/models/account.dart';
import 'package:minii_cargo/models/admin_cargo.dart';
import 'package:minii_cargo/models/cargo.dart';
import 'package:minii_cargo/utils/cargo_rules.dart';
import 'package:minii_cargo/utils/validators.dart';

class TestCargoRepository implements CargoRepository {
  final cargos = <Cargo>[];

  @override
  Future<List<AdminCargo>> listForAdmin() async => [
    for (final cargo in cargos)
      AdminCargo(
        cargo: cargo,
        owner: Account(
          id: cargo.ownerId,
          name: 'Бат',
          phone: '99112233',
          role: AccountRole.user,
        ),
      ),
  ];

  @override
  Future<int> getTariff() async => 2500;

  @override
  Future<void> setWeight(
    String cargoId,
    double weightKg, {
    required int expectedTariff,
  }) async {
    final cargo = cargos.singleWhere((item) => item.id == cargoId);
    if (!canSetWeight(cargo.status)) throw StateError('Жин оруулах боломжгүй.');
    _change(
      cargo,
      weightKg: weightKg,
      price: calculatePrice(weightKg, expectedTariff),
    );
  }

  @override
  Future<void> advance(String cargoId, CargoStatus nextStatus) async {
    final cargo = cargos.singleWhere((item) => item.id == cargoId);
    if (!canAdvance(cargo, nextStatus)) {
      throw StateError('Төлөв ахиулах боломжгүй.');
    }
    _change(cargo, status: nextStatus);
  }

  void _change(
    Cargo cargo, {
    CargoStatus? status,
    double? weightKg,
    int? price,
  }) {
    cargos[cargos.indexOf(cargo)] = Cargo(
      id: cargo.id,
      ownerId: cargo.ownerId,
      trackCode: cargo.trackCode,
      description: cargo.description,
      createdAt: cargo.createdAt,
      status: status ?? cargo.status,
      weightKg: weightKg ?? cargo.weightKg,
      price: price ?? cargo.price,
      history: {...cargo.history, ?status: DateTime.utc(2026, 12, 27)},
    );
  }

  @override
  Future<List<Cargo>> listMine(String ownerId) async =>
      cargos.where((cargo) => cargo.ownerId == ownerId).toList();

  @override
  Future<void> save(
    String ownerId,
    String trackCode,
    String description, {
    Cargo? cargo,
  }) async {
    if (cargo != null) cargos.remove(cargo);
    cargos.add(
      Cargo(
        id: 'cargo1',
        ownerId: ownerId,
        trackCode: normalizeTrackCode(trackCode),
        description: description,
        createdAt: DateTime.utc(2026, 12, 27),
      ),
    );
  }

  @override
  Future<void> delete(Cargo cargo, String ownerId) async =>
      cargos.remove(cargo);
}

class TestAuthRepository implements AuthRepository {
  TestAuthRepository([this.account]);

  Account? account;

  @override
  Future<Account?> restore() async => account;

  @override
  Future<Account> signIn(String phone, String password) async {
    if (password != 'test1234') {
      throw const AuthFailure('Утас эсвэл нууц үг буруу байна.');
    }
    return register('Бат', phone, password);
  }

  @override
  Future<Account> register(String name, String phone, String password) async {
    return account = Account(
      id: 'uid',
      name: name,
      phone: phone,
      role: AccountRole.user,
    );
  }

  @override
  Future<void> signOut() async => account = null;
}

void main() {
  testWidgets('Админ ачаа хайж, шүүж, жинлээд олгоно', (tester) async {
    const admin = Account(
      id: '2',
      name: 'Туршилтын админ',
      phone: '90000001',
      role: AccountRole.admin,
    );
    final cargos = TestCargoRepository();
    await cargos.save('1', 'ABC12345', 'Ном');
    await tester.pumpWidget(
      CargoApp(repository: TestAuthRepository(admin), cargos: cargos),
    );
    await tester.pumpAndSettle();
    expect(find.text('Бүртгүүлсэн (1)'), findsOneWidget);
    expect(find.textContaining('99112233'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'abc1');
    await tester.pumpAndSettle();
    expect(find.text('ABC12345'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '00000000');
    await tester.pumpAndSettle();
    expect(find.text('Тохирох ачаа олдсонгүй.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '9911');
    await tester.tap(find.text('Олгосон (0)'));
    await tester.pumpAndSettle();
    expect(find.text('ABC12345'), findsNothing);
    await tester.tap(find.text('Бүгд (1)'));
    await tester.pumpAndSettle();

    Future<void> openCargo() async {
      await tester.tap(find.text('ABC12345'));
      await tester.pumpAndSettle();
    }

    Future<void> advanceTo(String status) async {
      await tester.tap(find.text('Дараагийн төлөв: $status'));
      await tester.pumpAndSettle();
    }

    await openCargo();
    await advanceTo('Агуулахад ирсэн');
    expect(find.text('Агуулахад ирсэн (1)'), findsOneWidget);
    await openCargo();
    final transit = find.widgetWithText(
      FilledButton,
      'Дараагийн төлөв: Тээвэрлэж байна',
    );
    expect(tester.widget<FilledButton>(transit).onPressed, isNull);

    await tester.enterText(find.byType(EditableText), '2.5');
    await tester.pumpAndSettle();
    expect(find.text('Бодогдсон үнэ: 6250 ₮'), findsOneWidget);
    await tester.tap(find.text('Жин хадгалах'));
    await tester.pumpAndSettle();
    expect(cargos.cargos.single.price, 6250);

    for (final status in ['Тээвэрлэж байна', 'УБ-д ирсэн', 'Олгосон']) {
      await openCargo();
      await advanceTo(status);
    }
    expect(cargos.cargos.single.status, CargoStatus.issued);
    expect(cargos.cargos.single.history, contains(CargoStatus.issued));
    expect(find.text('Олгосон (1)'), findsOneWidget);
  });

  testWidgets('Нэвтрэх дэлгэц гарч, хоосон утсыг шалгана', (tester) async {
    await tester.pumpWidget(
      CargoApp(repository: TestAuthRepository(), cargos: TestCargoRepository()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Миний Карго'), findsOneWidget);
    await tester.tap(find.text('Нэвтрэх').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Утас 6–9 цифрээр эхэлсэн 8 оронтой байна.'),
      findsOneWidget,
    );
  });

  testWidgets('Энгийн хэрэглэгч админы замаас өөрийн нүүр рүү буцна', (
    tester,
  ) async {
    const user = Account(
      id: '1',
      name: 'Бат',
      phone: '99112233',
      role: AccountRole.user,
    );
    await tester.pumpWidget(
      CargoApp(
        repository: TestAuthRepository(user),
        cargos: TestCargoRepository(),
        initialLocation: '/admin',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Миний ачаа'), findsOneWidget);
    expect(find.text('Админ'), findsNothing);
  });

  testWidgets('Админ нэвтэрсэн төлөвөө сэргээж, гарах боломжтой', (
    tester,
  ) async {
    const admin = Account(
      id: '2',
      name: 'Туршилтын админ',
      phone: '90000001',
      role: AccountRole.admin,
    );
    final repository = TestAuthRepository(admin);
    await tester.pumpWidget(
      CargoApp(repository: repository, cargos: TestCargoRepository()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Админ'), findsOneWidget);
    await tester.tap(find.text('Гарах'));
    await tester.pumpAndSettle();
    expect(repository.account, isNull);
    expect(find.text('Шинээр бүртгүүлэх'), findsOneWidget);
  });

  testWidgets('Утас, нууц үгээ оруулж нэвтэрнэ', (tester) async {
    await tester.pumpWidget(
      CargoApp(repository: TestAuthRepository(), cargos: TestCargoRepository()),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), '99112233');
    await tester.enterText(fields.at(1), 'test1234');
    await tester.tap(find.text('Нэвтрэх').last);
    await tester.pumpAndSettle();
    expect(find.text('Сайн байна уу, Бат'), findsOneWidget);
  });

  testWidgets('Ачаа нэмэх, засах, баталгаажуулж устгах', (tester) async {
    const user = Account(
      id: '1',
      name: 'Бат',
      phone: '99112233',
      role: AccountRole.user,
    );
    final cargos = TestCargoRepository();
    await tester.pumpWidget(
      CargoApp(repository: TestAuthRepository(user), cargos: cargos),
    );
    await tester.pumpAndSettle();
    expect(find.text('Бүртгүүлсэн ачаа алга.'), findsOneWidget);

    await tester.tap(find.text('Ачаа нэмэх'));
    await tester.pumpAndSettle();
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), 'abc12345');
    await tester.enterText(fields.at(1), 'Ном');
    await tester.tap(find.text('Хадгалах'));
    await tester.pumpAndSettle();
    expect(find.text('ABC12345'), findsOneWidget);

    await tester.tap(find.text('ABC12345'));
    await tester.pumpAndSettle();
    expect(find.text('Төлөвийн түүх'), findsOneWidget);
    await tester.tap(find.text('Засах'));
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(1), 'Хоёр ном');
    await tester.tap(find.text('Хадгалах'));
    await tester.pumpAndSettle();
    expect(cargos.cargos.single.description, 'Хоёр ном');

    await tester.tap(find.text('ABC12345'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Устгах'));
    await tester.pumpAndSettle();
    expect(find.text('Ачаа устгах уу?'), findsOneWidget);
    await tester.tap(find.text('Болих'));
    await tester.pumpAndSettle();
    expect(cargos.cargos, hasLength(1));
    await tester.tap(find.text('Устгах'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Устгах'));
    await tester.pumpAndSettle();
    expect(find.text('Бүртгүүлсэн ачаа алга.'), findsOneWidget);
  });
}
