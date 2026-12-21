import 'package:flutter_test/flutter_test.dart';
import 'package:minii_cargo/utils/validators.dart';

void main() {
  test('Утас 6–9-өөр эхэлсэн 8 оронтой байна', () {
    expect(validatePhone('99112233'), isNull);
    expect(validatePhone('6911223'), isNotNull);
    expect(validatePhone('59112233'), isNotNull);
  });

  test('Нууц үг хамгийн багадаа зургаан тэмдэгттэй байна', () {
    expect(validatePassword(null), isNotNull);
    expect(validatePassword('abcde'), isNotNull);
    expect(validatePassword('abcdef'), isNull);
  });

  test('Трак кодын урт, тэмдэгт болон том үсэгт хөрвүүлэлтийг шалгана', () {
    expect(validateTrackCode('ABC1234'), isNotNull);
    expect(validateTrackCode('ABC12345'), isNull);
    expect(validateTrackCode('ABCDEFGHIJKLMNOPQRST'), isNull);
    expect(validateTrackCode('ABCDEFGHIJKLMNOPQRST1'), isNotNull);
    expect(validateTrackCode('ABC-1234'), isNotNull);
    expect(validateTrackCode('ABC1234Ө'), isNotNull);
    expect(normalizeTrackCode(' abc12345 '), 'ABC12345');
  });
}
