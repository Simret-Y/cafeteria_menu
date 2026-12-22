class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.role = 'customer',
  });

  final String id;
  final String name;
  final String email;
  final String role;

  factory AppUser.fromFirestore(String id, Map<String, dynamic> data) {
    return AppUser(
      id: id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? 'customer',
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'email': email,
        'role': role,
        'updatedAt': DateTime.now().toUtc(),
      };
}
