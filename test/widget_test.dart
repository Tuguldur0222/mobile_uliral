import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minii_cargo/data/auth_repository.dart';
import 'package:minii_cargo/main.dart';
import 'package:minii_cargo/models/account.dart';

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
    await tester.pumpWidget(CargoApp(repository: TestAuthRepository()));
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
      CargoApp(repository: TestAuthRepository(user), initialLocation: '/admin'),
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
    await tester.pumpWidget(CargoApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('Админ'), findsOneWidget);
    await tester.tap(find.text('Гарах'));
    await tester.pumpAndSettle();
    expect(repository.account, isNull);
    expect(find.text('Шинээр бүртгүүлэх'), findsOneWidget);
  });

  testWidgets('Утас, нууц үгээ оруулж нэвтэрнэ', (tester) async {
    await tester.pumpWidget(CargoApp(repository: TestAuthRepository()));
    await tester.pumpAndSettle();
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), '99112233');
    await tester.enterText(fields.at(1), 'test1234');
    await tester.tap(find.text('Нэвтрэх').last);
    await tester.pumpAndSettle();
    expect(find.text('Сайн байна уу, Бат'), findsOneWidget);
  });
}
