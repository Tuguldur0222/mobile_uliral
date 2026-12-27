import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minii_cargo/main.dart' as app;

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
  }
  expect(finder, findsWidgets);
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Firebase Emulator дээр бүртгэлээс олголт хүртэл', (
    tester,
  ) async {
    const emulator = bool.fromEnvironment('CARGO_FIREBASE_EMULATOR');
    expect(
      emulator,
      isTrue,
      reason: 'Энэ тестийг зөвхөн Firebase Emulator дээр ажиллуулна.',
    );
    const capture = bool.fromEnvironment('CARGO_CAPTURE_SCREENSHOTS');
    await app.main();

    Future<void> screenshot(String name) async {
      if (!capture) return;
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    }

    final start = find.text('Шинээр бүртгүүлэх');
    await waitFor(
      tester,
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            const {'Шинээр бүртгүүлэх', 'Гарах'}.contains(widget.data),
      ),
    );
    if (find.text('Гарах').evaluate().isNotEmpty) {
      await tap(tester, find.text('Гарах'));
    }
    await waitFor(tester, start);
    if (capture) {
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
    }
    await screenshot('01-login');

    final suffix = (DateTime.now().millisecondsSinceEpoch % 1000000)
        .toString()
        .padLeft(6, '0');
    final phone = '88$suffix';
    final track = 'MN$suffix';
    const password = 'CargoUser2026';
    final fields = find.byType(EditableText);
    await tap(tester, start);
    await tester.enterText(fields.at(0), 'Туршилтын хэрэглэгч');
    await tester.enterText(fields.at(1), phone);
    await tester.enterText(fields.at(2), password);
    await tap(tester, find.widgetWithText(FilledButton, 'Бүртгүүлэх'));
    await tap(tester, find.text('Ачаа нэмэх'));
    await tester.enterText(fields.at(0), track.toLowerCase());
    await tester.enterText(fields.at(1), 'Ном, хичээлийн хэрэгсэл');
    await tap(tester, find.text('Хадгалах'));
    await waitFor(tester, find.text(track));
    await screenshot('02-my-cargos');

    final firestore = FirebaseFirestore.instance;
    final permissionDenied = throwsA(
      isA<FirebaseException>().having(
        (error) => error.code,
        'code',
        'permission-denied',
      ),
    );
    await expectLater(
      firestore
          .collection('cargos')
          .get(const GetOptions(source: Source.server)),
      permissionDenied,
    );
    await expectLater(
      firestore
          .collection('settings')
          .doc('tariff')
          .get(const GetOptions(source: Source.server)),
      permissionDenied,
    );

    Future<void> signIn(String phone, String password) async {
      await waitFor(tester, start);
      await tester.enterText(fields.at(0), phone);
      await tester.enterText(fields.at(1), password);
      await tap(tester, find.widgetWithText(FilledButton, 'Нэвтрэх'));
    }

    await tap(tester, find.text('Гарах'));
    await signIn('90000001', 'CargoDemo2026');
    await waitFor(tester, find.text(track));
    await screenshot('03-admin-list');
    await tap(tester, find.text(track));
    await tap(tester, find.text('Дараагийн төлөв: Агуулахад ирсэн'));
    await tap(tester, find.text(track));
    await waitFor(tester, find.text('Жин хадгалах'));
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(
              FilledButton,
              'Дараагийн төлөв: Тээвэрлэж байна',
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(fields, '2.5');
    await waitFor(tester, find.textContaining('Бодогдсон үнэ:'));
    await screenshot('04-weight-price');
    await tap(tester, find.text('Жин хадгалах'));

    for (final status in ['Тээвэрлэж байна', 'УБ-д ирсэн', 'Олгосон']) {
      await tap(tester, find.text(track));
      await tap(tester, find.text('Дараагийн төлөв: $status'));
    }
    await waitFor(tester, find.textContaining('Олгосон ('));
    await tap(tester, find.text('Гарах'));
    await signIn(phone, password);
    await waitFor(tester, find.text(track));
    expect(find.text('Нийт төлбөр: 0 ₮'), findsOneWidget);
    await tap(tester, find.text(track));
    expect(find.text('Төлөв: Олгосон'), findsOneWidget);
    expect(find.text('Жин: 2.5 кг'), findsOneWidget);
    expect(find.text('Устгах'), findsNothing);
    expect(find.text('Төлөвийн түүх'), findsOneWidget);
    await screenshot('05-issued-history');
  });
}
