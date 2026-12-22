import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/app_user.dart';
import '../../domain/repositories/user_repository.dart';

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  Future<AppUser?> getUser(String id) async {
    final doc = await _users.doc(id).get();
    return doc.exists ? AppUser.fromFirestore(doc.id, doc.data()!) : null;
  }

  @override
  Future<void> saveUser(AppUser user) {
    return _users.doc(user.id).set(user.toFirestore(), SetOptions(merge: true));
  }

  @override
  Stream<AppUser?> watchUser(String id) {
    return _users.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AppUser.fromFirestore(doc.id, doc.data()!);
    });
  }
}
