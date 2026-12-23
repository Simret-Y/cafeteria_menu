import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/menu_item.dart';

class FirestoreMenuRepository {
  FirestoreMenuRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _items =>
      _firestore.collection('menuItems');

  Future<List<MenuItem>> getAllItems() async {
    final snapshot = await _items.get();
    return snapshot.docs
        .map((doc) => MenuItem.fromJson(doc.data(), documentId: doc.id))
        .toList();
  }

  Future<MenuItem?> getItemById(String id) async {
    final doc = await _items.doc(id).get();
    if (!doc.exists) return null;
    return MenuItem.fromJson(doc.data()!, documentId: doc.id);
  }

  Stream<List<MenuItem>> watchAvailableItems() {
    return _items.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => MenuItem.fromJson(doc.data(), documentId: doc.id))
        .where((item) => item.isAvailable)
        .toList());
  }

  Stream<List<MenuItem>> watchAllItems() {
    return _items.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => MenuItem.fromJson(doc.data(), documentId: doc.id))
        .toList());
  }

  Future<void> updateAvailability(String id, bool isAvailable) {
    return _items.doc(id).update({'isAvailable': isAvailable});
  }
}
