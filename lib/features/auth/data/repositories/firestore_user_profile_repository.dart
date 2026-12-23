import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/user_profile_repository.dart';

class FirestoreUserProfileRepository implements UserProfileRepository {
  FirestoreUserProfileRepository({this.firestore});

  final FirebaseFirestore? firestore;

  FirebaseFirestore get _database => firestore ?? FirebaseFirestore.instance;

  @override
  Future<String?> getRole(String uid) async {
    final document = await _database.collection('users').doc(uid).get();
    final data = document.data();
    final role = data?['role'];
    return role is String ? role : null;
  }

  @override
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
  }) {
    return _database.collection('users').doc(uid).set({
      'name': name,
      'email': email,
      'role': 'customer',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
