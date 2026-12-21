import '../models/cargo.dart';

int tariffForStudentCode(String studentCode) {
  final lastDigit = RegExp(r'[0-9]$').firstMatch(studentCode.trim());
  if (lastDigit == null) {
    throw ArgumentError('Оюутны код цифрээр төгсөх ёстой.');
  }
  return 2500 + 100 * int.parse(lastDigit.group(0)!);
}

bool isValidWeight(double weightKg) =>
    weightKg.isFinite && weightKg > 0 && weightKg <= 1000;

int calculatePrice(double weightKg, int tariff) {
  if (!isValidWeight(weightKg)) {
    throw ArgumentError('Жин 0-ээс их, 1000 кг хүртэл байна.');
  }
  final price = (weightKg * tariff).round();
  return price < 3000 ? 3000 : price;
}

bool canSetWeight(CargoStatus status) => status == CargoStatus.warehouse;

bool canAdvance(Cargo cargo, CargoStatus nextStatus) {
  if (nextStatus.index != cargo.status.index + 1) return false;
  if (nextStatus == CargoStatus.inTransit) {
    final weight = cargo.weightKg;
    return weight != null && isValidWeight(weight);
  }
  return true;
}

bool canEditCargo(Cargo cargo, String userId) =>
    cargo.ownerId == userId && cargo.status == CargoStatus.registered;

int totalUnissuedPrice(Iterable<Cargo> cargos) {
  var total = 0;
  for (final cargo in cargos) {
    if (cargo.status != CargoStatus.issued) {
      total += cargo.price ?? 0;
    }
  }
  return total;
}
