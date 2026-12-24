import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../../../cart/domain/entities/cart_item.dart';
import '../../../cart/domain/entities/checkout_order.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/repositories/order_repository.dart';

class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  static Map<String, dynamic> checkoutOrderData(CheckoutOrder order) {
    return {
      'customerName': order.customerName,
      'userId': order.userId,
      'items': [
        for (final item in order.items)
          {
            'menuItemId': item.menuItemId,
            'name': item.name,
            'unitPrice': item.unitPrice,
            'quantity': item.quantity,
            'subtotal': item.subtotal,
          },
      ],
      'totalAmount': order.totalPrice,
      'totalPrice': order.totalPrice,
      'status': order.status,
      'estimatedWaitMinutes': order.estimatedWaitMinutes,
      'pickupToken': order.pickupToken,
      'phoneNumber': order.phoneNumber,
      'pickupNote': order.pickupNote,
      'paymentMethod': order.paymentMethod?.name ?? 'counter',
      'createdAt': order.createdAt.toUtc(),
      'updatedAt': order.updatedAt.toUtc(),
    };
  }

  Order _orderFromDocument(DocumentSnapshot<Map<String, dynamic>> document) {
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
            final menuItem = MenuItem(
              id: item['menuItemId'] as String? ?? menuData['id'] as String? ?? '',
              name: menuData['name'] as String? ?? '',
              description: menuData['description'] as String? ?? '',
              price: (menuData['price'] as num?)?.toDouble() ?? 0,
              imageUrl: menuData['imageUrl'] as String? ?? 'meal',
              category: menuData['category'] as String? ?? 'Uncategorized',
              isAvailable: menuData['isAvailable'] as bool? ?? true,
              prepTimeMinutes:
                  (menuData['preparationTime'] as num?)?.toInt() ?? 10,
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

  @override
  Stream<List<Order>> watchAllOrders() {
    return _orders.snapshots().map((snapshot) {
      final orders = snapshot.docs.map(_orderFromDocument).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    });
  }

  @override
  Stream<Order?> watchOrder(String id) {
    return _orders.doc(id).snapshots().map((document) {
      if (!document.exists) return null;
      return _orderFromDocument(document);
    });
  }

  @override
  Future<Order> createOrder(Order order) async {
    final document = await _orders.add(order.toFirestore());
    final saved = await document.get();
    return _orderFromDocument(saved);
  }

  @override
  Future<Order> updateStatus(String id, OrderStatus status) async {
    final reference = _orders.doc(id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) {
        throw ArgumentError('Order "$id" does not exist.');
      }
      final current = OrderStatus.fromApi(
        snapshot.data()?['status'] as String?,
      );
      if (current != status && !current.canTransitionTo(status)) {
        throw StateError(
          'Invalid order transition: ${current.name} to ${status.name}.',
        );
      }
      transaction.update(reference, {
        'status': status.name,
        'updatedAt': Timestamp.now(),
      });
    });
    final saved = await reference.get();
    return _orderFromDocument(saved);
  }
}
