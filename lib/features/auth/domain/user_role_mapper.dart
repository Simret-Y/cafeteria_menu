import '../presentation/providers/auth_providers.dart';

UserRole userRoleFromString(String? role) {
  switch (role?.trim().toLowerCase()) {
    case 'staff':
      return UserRole.staff;
    case 'manager':
    case 'admin':
      return UserRole.manager;
    case 'customer':
    default:
      return UserRole.customer;
  }
}

String userRoleToString(UserRole role) => switch (role) {
      UserRole.customer => 'customer',
      UserRole.staff => 'staff',
      UserRole.manager => 'manager',
    };
