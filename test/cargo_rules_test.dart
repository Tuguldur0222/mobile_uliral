import 'package:flutter_test/flutter_test.dart';
import 'package:minii_cargo/models/cargo.dart';
import 'package:minii_cargo/utils/cargo_rules.dart';

Cargo sampleCargo({
  CargoStatus status = CargoStatus.registered,
  double? weightKg,
  int? price,
}) => Cargo(
  id: 'cargo1',
  ownerId: 'user1',
  trackCode: 'ABC12345',
  description: 'Ном',
  createdAt: DateTime.utc(2026, 12, 27),
  status: status,
  weightKg: weightKg,
  price: price,
);

void main() {
  test('Тарифыг оюутны кодын сүүлийн цифрээр олно', () {
    expect(tariffForStudentCode('ABC0'), 2500);
    expect(tariffForStudentCode('ABC7'), 3200);
    expect(() => tariffForStudentCode('ABC'), throwsArgumentError);
  });

  test('Үнийг бүхэл төгрөгт дугуйлж, 3000₮-ийн доод үнэ хэрэглэнэ', () {
    expect(calculatePrice(2.5, 2500), 6250);
    expect(calculatePrice(1.234, 2500), 3085);
    expect(calculatePrice(1.2342, 2500), 3086);
    expect(calculatePrice(0.5, 2500), 3000);
  });

  test('Жин 0-ээс их, 1000 кг хүртэл байна', () {
    expect(isValidWeight(0), isFalse);
    expect(isValidWeight(1000), isTrue);
    expect(isValidWeight(1000.1), isFalse);
    expect(isValidWeight(double.nan), isFalse);
    expect(() => calculatePrice(-1, 2500), throwsArgumentError);
  });

  test('Жин зөвхөн агуулахад ирсэн үед оруулна', () {
    for (final status in CargoStatus.values) {
      expect(canSetWeight(status), status == CargoStatus.warehouse);
    }
  });

  test('Төлөвийг зөвхөн нэг алхмаар урагшлуулна', () {
    for (final from in CargoStatus.values) {
      for (final to in CargoStatus.values) {
        expect(
          canAdvance(sampleCargo(status: from, weightKg: 1), to),
          to.index == from.index + 1,
          reason: '${from.name} → ${to.name}',
        );
      }
    }
  });

  test('Жингүй ачааг тээвэрлэх төлөвт шилжүүлэхгүй', () {
    final cargo = sampleCargo(status: CargoStatus.warehouse);
    expect(canAdvance(cargo, CargoStatus.inTransit), isFalse);
  });

  test('Эзэмшигч бүртгүүлсэн ачаагаа засах эрхтэй', () {
    expect(canEditCargo(sampleCargo(), 'user1'), isTrue);
    expect(canEditCargo(sampleCargo(), 'user2'), isFalse);
    expect(
      canEditCargo(sampleCargo(status: CargoStatus.warehouse), 'user1'),
      isFalse,
    );
  });

  test('Олгосон болон үнэ бодогдоогүй ачааг нийт төлбөрт нэмэхгүй', () {
    expect(
      totalUnissuedPrice([
        sampleCargo(),
        sampleCargo(status: CargoStatus.warehouse, price: 6250),
        sampleCargo(status: CargoStatus.issued, price: 3000),
      ]),
      6250,
    );
  });
}
