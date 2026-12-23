enum AccountRole { user, admin }

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
  });

  final String id;
  final String name;
  final String phone;
  final AccountRole role;
}
