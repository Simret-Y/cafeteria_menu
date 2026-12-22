import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_user.freezed.dart';

@freezed
abstract class AppUser with _$AppUser {
  const factory AppUser({
    required String id,
    required String name,
    required String email,
    @Default('customer') String role,
  }) = _AppUser;

  const AppUser._();

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'email': email,
        'role': role,
        'updatedAt': DateTime.now().toUtc(),
      };

  factory AppUser.fromFirestore(String id, Map<String, dynamic> data) {
    return AppUser(
      id: id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? 'customer',
    );
  }
}
