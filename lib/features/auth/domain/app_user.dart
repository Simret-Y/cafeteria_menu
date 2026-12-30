import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.role = 'customer',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AppUser.fromFirestore(String id, Map<String, dynamic> data) {
    return AppUser(
      id: id,
      name: data['displayName'] as String? ?? data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? 'customer',
      createdAt: _safeParseDateTime(data['createdAt']),
      updatedAt: _safeParseDateTime(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    final now = DateTime.now().toUtc();
    return {
      'displayName': name,
      'email': email,
      'role': role,
      'createdAt': (createdAt ?? now).toUtc(),
      'updatedAt': now,
    };
  }

  static DateTime? _safeParseDateTime(dynamic timestamp) {
    if (timestamp is DateTime) {
      return timestamp;
    } else if (timestamp is Timestamp) {
      return timestamp.toDate();
    }
    return null;
  }
}
