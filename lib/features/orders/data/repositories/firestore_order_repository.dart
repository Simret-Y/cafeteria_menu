import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../../domain/models/order.dart';
import '../../domain/models/order_item.dart';
import '../../domain/repositories/order_repository.dart';

class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  Map<String, dynamic> _fromFirestoreDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = Map<String, dynamic>.from(doc.data() ?? const {});
    final createdAt = data['createdAt'];
    if (createdAt is Timestamp) {
      data['createdAt'] = createdAt.toDate().toUtc().toIso8601String();
    }
    return data;
  }

  @override
  Future<List<Order>> getAllOrders() async {
    final snapshot = await _orders
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => Order.fromMap(doc.id, _fromFirestoreDoc(doc)))
        .toList();
  }

  @override
  Future<Order?> getOrderById(String id) async {
    final doc = await _orders.doc(id).get();
    if (!doc.exists) return null;
    return Order.fromMap(doc.id, _fromFirestoreDoc(doc));
  }

  @override
  Future<Order> createOrder({
    required String customerName,
    required List<OrderItem> items,
    int estimatedWaitMinutes = 10,
  }) async {
    final now = DateTime.now().toUtc();
    final data = {
      'customerName': customerName,
      'items': items.map((item) => item.toMap()).toList(),
      'status': OrderStatus.placed.name,
      'createdAt': Timestamp.fromDate(now),
      'estimatedWaitMinutes': estimatedWaitMinutes,
    };
    final doc = await _orders.add(data);
    final saved = await doc.get();
    return Order.fromMap(doc.id, _fromFirestoreDoc(saved));
  }

  @override
  Future<Order> updateOrderStatus(String orderId, OrderStatus status) async {
    final ref = _orders.doc(orderId);
    await ref.update({'status': status.name});
    final updated = await ref.get();
    if (!updated.exists) throw ArgumentError('Order $orderId not found');
    return Order.fromMap(updated.id, _fromFirestoreDoc(updated));
  }

  @override
  Stream<List<Order>> watchAllOrders() {
    return _orders
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Order.fromMap(doc.id, _fromFirestoreDoc(doc)))
            .toList());
  }

  @override
  Stream<Order?> watchOrderById(String id) {
    return _orders.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Order.fromMap(doc.id, _fromFirestoreDoc(doc));
    });
  }
}
