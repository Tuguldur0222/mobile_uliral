import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minii_cargo/data/auth_repository.dart';
import 'package:minii_cargo/data/cargo_repository.dart';
import 'package:minii_cargo/main.dart';
import 'package:minii_cargo/models/account.dart';
import 'package:minii_cargo/models/cargo.dart';
import 'package:minii_cargo/utils/validators.dart';

class TestCargoRepository implements CargoRepository {
  final cargos = <Cargo>[];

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
