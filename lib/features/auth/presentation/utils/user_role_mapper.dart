import '../providers/auth_providers.dart';

/// Maps Firestore role strings (used by Tinsae's `AppUser.role`) to the
/// app's [UserRole] enum used by routing and navigation.
abstract final class UserRoleMapper {
  /// Parses [rawRole] safely, defaulting unknown values to [UserRole.customer].
  static UserRole fromString(String? rawRole) {
    return switch (rawRole?.trim().toLowerCase()) {
      'staff' => UserRole.staff,
      'manager' => UserRole.manager,
      _ => UserRole.customer,
    };
  }

  /// Converts [role] to the canonical Firestore role string.
  static String toRoleString(UserRole role) => role.name;
}
