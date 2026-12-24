enum CargoStatus {
  registered('Бүртгүүлсэн'),
  warehouse('Агуулахад ирсэн'),
  inTransit('Тээвэрлэж байна'),
  arrivedInUb('УБ-д ирсэн'),
  issued('Олгосон');

  const CargoStatus(this.label);

  final String label;
}

class Cargo {
  const Cargo({
    required this.id,
    required this.ownerId,
    required this.trackCode,
    required this.description,
    required this.createdAt,
    this.status = CargoStatus.registered,
    this.weightKg,
    this.price,
    this.history = const {},
  });

  final String id;
  final String ownerId;
  final String trackCode;
  final String description;
  final DateTime createdAt;
  final CargoStatus status;
  final double? weightKg;
  final int? price;
  final Map<CargoStatus, DateTime> history;
}
