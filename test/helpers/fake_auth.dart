import 'package:cafeteria_app/features/auth/domain/auth_repository.dart';
import 'package:cafeteria_app/features/auth/domain/user_profile_repository.dart';
import 'package:cafeteria_app/main.dart';

class FakeAuthRepository implements AuthRepository {
  @override
  Stream<AuthenticatedIdentity?> authStateChanges() => const Stream.empty();

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async => 'test-token';

  @override
  Future<AuthenticatedIdentity> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    return AuthenticatedIdentity(
      uid: 'test-user',
      email: email,
      displayName: displayName,
    );
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<AuthenticatedIdentity> signIn(String email, String password) async {
    return AuthenticatedIdentity(uid: 'test-user', email: email);
  }
}

class FakeUserProfileRepository implements UserProfileRepository {
  FakeUserProfileRepository(this.role);

  final String role;

  @override
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
  }) async {}

  @override
  Future<String?> getRole(String uid) async => role;
}

CafeteriaApp fakeAuthApp({String role = 'customer'}) => CafeteriaApp(
  authRepository: FakeAuthRepository(),
  userProfileRepository: FakeUserProfileRepository(role),
);
