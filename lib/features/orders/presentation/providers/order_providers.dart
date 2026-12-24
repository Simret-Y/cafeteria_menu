
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../data/repositories/firestore_order_repository.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../../cart/domain/entities/checkout_order.dart';
import '../../../cart/domain/entities/cart_item.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../domain/repositories/order_repository.dart';

/// Shared repository for creating, reading, and updating customer orders.
///
/// Tests can override this provider with an in-memory fake repository.
final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => FirestoreOrderRepository(),
);

/// Watches one order by its Firestore document ID.
final orderByIdProvider = StreamProvider.family<Order?, String>((ref, orderId) {
  if (Firebase.apps.isEmpty) {
    final order = ref.watch(orderProvider).cast<Order?>().firstWhere(
          (item) => item?.id == orderId,
          orElse: () => null,
        );
    return Stream<Order?>.value(order);
  }
  return ref.watch(orderRepositoryProvider).watchOrder(orderId);
});

class OrderNotifier extends Notifier<List<Order>> {
  @override
  List<Order> build() => const [];

  void trackFromCheckout(CheckoutOrder checkout) {
    final existing =
        state.indexWhere((order) => order.id == checkout.orderId);
    if (existing >= 0) return;
    final items = checkout.items.map((line) {
      return CartItem(
        menuItem: MenuItem(
          id: line.menuItemId,
          name: line.name,
          description: '',
          price: line.unitPrice,
          category: 'Checkout',
          isAvailable: true,
          prepTimeMinutes: 10,
        ),
        quantity: line.quantity,
      );
    }).toList();
    state = [
      Order(
        id: checkout.orderId,
        customerName: checkout.customerName ?? '',
        items: items,
        totalPrice: checkout.totalPrice,
        estimatedWaitMinutes: checkout.estimatedWaitMinutes,
        createdAt: checkout.createdAt,
        status: OrderStatus.fromApi(checkout.status),
        userId: checkout.userId,
        pickupToken: checkout.pickupToken,
        phoneNumber: checkout.phoneNumber,
        pickupNote: checkout.pickupNote,
        paymentMethod: checkout.paymentMethod?.name ?? 'counter',
        updatedAt: checkout.updatedAt,
      ),
      ...state,
    ];
  }

  Future<void> updateStatus(String id, OrderStatus status) async {
    final index = state.indexWhere((order) => order.id == id);
    if (index < 0) return;
    final current = state[index];
    if (current.status == status ||
        current.status.canTransitionTo(status)) {
      state = [
        for (final order in state)
          if (order.id == id) order.copyWith(status: status) else order,
      ];
    } else {
      throw StateError(
        'Invalid order transition: ${current.status.name} to ${status.name}.',
      );
    }
  }
}

final orderProvider =
    NotifierProvider<OrderNotifier, List<Order>>(OrderNotifier.new);

final latestOrderProvider = Provider<Order?>((ref) {
  final orders = ref.watch(orderProvider);
  return orders.isEmpty ? null : orders.first;
});

final activeOrdersProvider = Provider<List<Order>>((ref) {
  return ref
      .watch(orderProvider)
      .where((order) => order.status.isActive)
      .toList();
});
