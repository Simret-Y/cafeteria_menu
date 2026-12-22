import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/order.dart';
import '../../domain/models/order_item.dart';
import '../../domain/repositories/order_repository.dart';
import '../../domain/services/estimated_wait_time_calculator.dart';
import '../../data/repositories/in_memory_order_repository.dart';
import '../../data/repositories/firestore_order_repository.dart';
import '../../../cart/domain/models/cart_item.dart';

// ── Repository provider ────────────────────────────────────────────────────

/// Singleton in-memory repository.  Shared across the app so that the staff
/// dashboard and customer tracking screen see the same state.
final orderRepositoryProvider = Provider<OrderRepository>(
  (_) => InMemoryOrderRepository(),
);

/// Optional provider for Firebase-backed orders. Override
/// [orderRepositoryProvider] with this implementation after Firebase setup.
final firestoreOrderRepositoryProvider = Provider<OrderRepository>(
  (_) => FirestoreOrderRepository(),
);

// ── State notifier ─────────────────────────────────────────────────────────

/// Manages the application-level list of orders with reactive state updates.
class OrderNotifier extends AsyncNotifier<List<Order>> {
  OrderRepository get _repo => ref.read(orderRepositoryProvider);

  @override
  Future<List<Order>> build() async {
    final repo = _repo;
    final subscription = repo.watchAllOrders().listen(
      (orders) => state = AsyncData(orders),
      onError: (Object error, StackTrace stackTrace) {
        state = AsyncError(error, stackTrace);
      },
    );
    ref.onDispose(subscription.cancel);
    return repo.getAllOrders();
  }

  /// Creates a new order from the customer's current [cartItems] and refreshes
  /// the order list.  Returns the newly created [Order].
  Future<Order> createOrder({
    required List<CartItem> cartItems,
    required String customerName,
  }) async {
    final items = cartItems
        .map((cartItem) =>
            OrderItem(menuItem: cartItem.menuItem, quantity: cartItem.quantity))
        .toList();

    final activeOrders = await _repo.getAllOrders();
    final itemQuantity =
        items.fold<int>(0, (sum, item) => sum + item.quantity);
    const calculator = EstimatedWaitTimeCalculator();
    final estimate = calculator.calculate(
      activeOrders: activeOrders,
      newOrderItemQuantity: itemQuantity,
    );

    final newOrder = await _repo.createOrder(
      customerName: customerName,
      items: items,
      estimatedWaitMinutes: estimate,
    );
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
            .where((order) =>
                order.status == OrderStatus.placed ||
                order.status == OrderStatus.preparing)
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

final orderByIdProvider = StreamProvider.family<Order?, String>((ref, id) {
  return ref.watch(orderRepositoryProvider).watchOrderById(id);
});

final estimatedWaitProvider =
    Provider.family<int, Order>((ref, order) {
  const calculator = EstimatedWaitTimeCalculator();
  return calculator.forExistingOrder(order: order, now: DateTime.now());
});
