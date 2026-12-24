import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';

class FirestoreMenuRepository implements MenuRepository {
  FirestoreMenuRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Future<List<MenuItem>> fetchMenuItems() async {
    final snapshot = await _items.get();
    return snapshot.docs
        .map((doc) => _menuItemFromDocument(doc))
        .toList();
  }

  CollectionReference<Map<String, dynamic>> get _items =>
      _firestore.collection('menuItems');

  Stream<List<MenuItem>> watchAvailableItems() {
    return _items.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => _menuItemFromDocument(doc))
          .where((item) => item.isAvailable)
          .toList(),
    );
  }

  Stream<List<MenuItem>> watchAllItems() {
    return _items.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => _menuItemFromDocument(doc))
          .toList(),
    );
  }

  @override
  Future<void> updateAvailability(String id, bool isAvailable) {
    return _items.doc(id).update({'isAvailable': isAvailable});
  }

  MenuItem _menuItemFromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    return MenuItem(
      id: document.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      imageUrl: data['imageUrl'] as String? ?? 'meal',
      category: data['category'] as String? ?? 'Uncategorized',
      isAvailable: data['isAvailable'] as bool? ?? true,
      prepTimeMinutes:
          (data['preparationTime'] as num?)?.toInt() ??
          (data['prepTimeMinutes'] as num?)?.toInt() ??
          10,
    );
  }
}
