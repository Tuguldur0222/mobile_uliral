import 'package:flutter_test/flutter_test.dart';
import 'package:minii_cargo/main.dart';

void main() {
  testWidgets('Аппын эхний дэлгэц гарна', (tester) async {
    await tester.pumpWidget(const CargoApp());

    expect(find.text('Миний Карго'), findsOneWidget);
    expect(find.text('Ачаа бүртгэл, хяналт'), findsOneWidget);
  });
}
