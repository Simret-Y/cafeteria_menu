import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/order.dart';
import '../../domain/models/order_item.dart';
import '../../domain/repositories/order_repository.dart';
import '../../data/repositories/in_memory_order_repository.dart';
import '../../../cart/domain/models/cart_item.dart';

// ── Repository provider ────────────────────────────────────────────────────

/// Singleton in-memory repository.  Shared across the app so that the staff
/// dashboard and customer tracking screen see the same state.
final orderRepositoryProvider = Provider<OrderRepository>(
  (_) => InMemoryOrderRepository(),
);

// ── State notifier ─────────────────────────────────────────────────────────

/// Manages the application-level list of orders with reactive state updates.
class OrderNotifier extends AsyncNotifier<List<Order>> {
  OrderRepository get _repo => ref.read(orderRepositoryProvider);

  @override
  Future<List<Order>> build() => _repo.getAllOrders();

  /// Creates a new order from the customer's current [cartItems] and refreshes
  /// the order list.  Returns the newly created [Order].
  Future<Order> createOrder({
    required List<CartItem> cartItems,
    required String customerName,
  }) async {
    final items = cartItems
        .map((c) => OrderItem(menuItem: c.menuItem, quantity: c.quantity))
        .toList();

    final newOrder = await _repo.createOrder(
      customerName: customerName,
      items: items,
    );
    // Refresh state.
    state = AsyncData(await _repo.getAllOrders());
    return newOrder;
  }

  /// Transitions [orderId] to [status] and refreshes.
  Future<void> updateStatus(String orderId, OrderStatus status) async {
    await _repo.updateOrderStatus(orderId, status);
    state = AsyncData(await _repo.getAllOrders());
  }
}

/// The primary order provider.
///
/// Exposed as [AsyncValue<List<Order>>] so that the UI can easily show
/// loading / error / data states.
final orderProvider = AsyncNotifierProvider<OrderNotifier, List<Order>>(
  OrderNotifier.new,
);

// ── Derived providers ──────────────────────────────────────────────────────

/// Returns all active orders (placed or preparing) — used by the staff dashboard.
final activeOrdersProvider = Provider<List<Order>>((ref) {
  return ref.watch(orderProvider).maybeWhen(
        data: (orders) => orders
            .where((o) =>
                o.status == OrderStatus.placed ||
                o.status == OrderStatus.preparing)
            .toList(),
        orElse: () => [],
      );
});

/// Returns the most-recently placed order for the Order Tracking screen.
final latestOrderProvider = Provider<Order?>((ref) {
  return ref.watch(orderProvider).maybeWhen(
        data: (orders) => orders.isNotEmpty ? orders.first : null,
        orElse: () => null,
      );
});
