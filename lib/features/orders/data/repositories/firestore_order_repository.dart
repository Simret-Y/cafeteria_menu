import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../../../cart/domain/entities/cart_item.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';

class FirestoreOrderRepository {
  FirestoreOrderRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  Order _orderFromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};

    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];

    final rawItems = data['items'];
    final cartItems = rawItems is List
        ? rawItems.whereType<Map>().map((rawItem) {
            final item = Map<String, dynamic>.from(rawItem);
            final rawMenuItem = item['menuItem'];
            final menuData = rawMenuItem is Map
                ? Map<String, dynamic>.from(rawMenuItem)
                : const <String, dynamic>{};
            final menuItem = MenuItem.fromJson(
              menuData,
              documentId:
                  item['menuItemId'] as String? ?? menuData['id'] as String?,
            );
            return CartItem(
              menuItem: menuItem,
              quantity: (item['quantity'] as num?)?.toInt() ?? 1,
            );
          }).toList()
        : <CartItem>[];

    return Order(
      id: document.id,
      customerName: data['customerName'] as String? ?? '',
      items: cartItems,
      totalPrice:
          (data['totalAmount'] as num?)?.toDouble() ??
          (data['totalPrice'] as num?)?.toDouble() ??
          0,
      estimatedWaitMinutes:
          (data['estimatedWaitMinutes'] as num?)?.toInt() ?? 10,
      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.tryParse(createdAt?.toString() ?? '') ?? DateTime.now(),
      status: OrderStatus.fromApi(data['status'] as String?),
      userId: data['userId'] as String?,
      pickupToken: data['pickupToken'] as String?,
      phoneNumber: data['phoneNumber'] as String?,
      pickupNote: data['pickupNote'] as String?,
      paymentMethod: data['paymentMethod'] as String? ?? 'counter',
      updatedAt: updatedAt is Timestamp
          ? updatedAt.toDate()
          : DateTime.tryParse(updatedAt?.toString() ?? ''),
    );
  }

  Future<List<Order>> getAllOrders() async {
    final snapshot = await _orders
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map(_orderFromDocument).toList();
  }

  Future<Order?> getOrderById(String id) async {
    final document = await _orders.doc(id).get();
    if (!document.exists) return null;
    return _orderFromDocument(document);
  }

  Stream<List<Order>> watchAllOrders() {
    return _orders.snapshots().map((snapshot) {
      final orders = snapshot.docs.map(_orderFromDocument).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    });
  }

  Stream<Order?> watchOrder(String id) {
    return _orders.doc(id).snapshots().map((document) {
      if (!document.exists) return null;
      return _orderFromDocument(document);
    });
  }

  Future<Order> createOrder(Order order) async {
    final document = await _orders.add(order.toFirestore());
    final saved = await document.get();
    return _orderFromDocument(saved);
  }

  Future<Order> updateStatus(String id, OrderStatus status) async {
    final reference = _orders.doc(id);
    await reference.update({
      'status': status.name,
      'updatedAt': Timestamp.now(),
    });
    final saved = await reference.get();
    return _orderFromDocument(saved);
  }
}
