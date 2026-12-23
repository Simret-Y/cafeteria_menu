class AuthenticatedIdentity {
  const AuthenticatedIdentity({
    required this.uid,
    required this.email,
    this.displayName,
  });

  final String uid;
  final String email;
  final String? displayName;
}

abstract interface class AuthRepository {
  Stream<AuthenticatedIdentity?> authStateChanges();

  Future<AuthenticatedIdentity> signIn(String email, String password);

  Future<AuthenticatedIdentity> register(
    String email,
    String password, {
    String? displayName,
  });

  Future<void> signOut();

  Future<String?> getIdToken({bool forceRefresh = false});
}
