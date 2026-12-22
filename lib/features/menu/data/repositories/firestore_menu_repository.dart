import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';

class FirestoreMenuRepository implements MenuRepository {
  FirestoreMenuRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _menu =>
      _firestore.collection('menuItems');

  @override
  Future<List<MenuItem>> getAll() async {
    final snapshot = await _menu.get();
    return snapshot.docs
        .map((doc) => MenuItem.fromFirestore(doc.id, doc.data()))
        .where((item) => item.isAvailable)
        .toList();
  }

  @override
  Future<MenuItem?> getById(String id) async {
    final doc = await _menu.doc(id).get();
    return doc.exists ? MenuItem.fromFirestore(doc.id, doc.data()!) : null;
  }

  @override
  Future<List<MenuItem>> getByCategory(MenuCategory category) async {
    final snapshot =
        await _menu.where('category', isEqualTo: category.name).get();
    return snapshot.docs
        .map((doc) => MenuItem.fromFirestore(doc.id, doc.data()))
        .where((item) => item.isAvailable)
        .toList();
  }

  @override
  Future<void> updateAvailability(String id, bool isAvailable) {
    return _menu.doc(id).update({'isAvailable': isAvailable});
  }

  @override
  Stream<List<MenuItem>> watchAll() {
    return _menu.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => MenuItem.fromFirestore(doc.id, doc.data()))
        .toList());
  }
}
