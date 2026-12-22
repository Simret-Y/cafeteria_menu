import '../models/app_user.dart';

abstract class UserRepository {
  Future<AppUser?> getUser(String id);
  Future<void> saveUser(AppUser user);
  Stream<AppUser?> watchUser(String id);
}
