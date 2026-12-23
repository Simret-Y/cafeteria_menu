abstract interface class UserProfileRepository {
  Future<String?> getRole(String uid);

  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
  });
}
