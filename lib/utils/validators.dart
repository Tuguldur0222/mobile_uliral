final _phonePattern = RegExp(r'^[6-9][0-9]{7}$');
final _trackCodePattern = RegExp(r'^[A-Za-z0-9]{8,20}$');

String? validatePhone(String? value) {
  if (!_phonePattern.hasMatch(value?.trim() ?? '')) {
    return 'Утас 6–9 цифрээр эхэлсэн 8 оронтой байна.';
  }
  return null;
}

String? validatePassword(String? value) {
  if ((value?.runes.length ?? 0) < 6) {
    return 'Нууц үг хамгийн багадаа 6 тэмдэгттэй байна.';
  }
  return null;
}

String? validateTrackCode(String? value) {
  if (!_trackCodePattern.hasMatch(value?.trim() ?? '')) {
    return 'Трак код 8–20 латин үсэг эсвэл цифрээс бүрдэнэ.';
  }
  return null;
}

String normalizeTrackCode(String value) => value.trim().toUpperCase();
