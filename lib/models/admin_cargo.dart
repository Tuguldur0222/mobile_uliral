import 'account.dart';
import 'cargo.dart';

class AdminCargo {
  const AdminCargo({required this.cargo, required this.owner});

  final Cargo cargo;
  final Account owner;
}
