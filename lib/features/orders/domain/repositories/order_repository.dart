import '../models/order.dart';
import '../models/order_item.dart';

/// Abstract repository interface for the orders feature.
abstract class OrderRepository {
  /// Returns every order, most-recent first.
  Future<List<Order>> getAllOrders();

  /// Returns a single [Order] by [id], or `null` when not found.
  Future<Order?> getOrderById(String id);

  /// Persists a new [Order] and returns the saved instance.
  Future<Order> createOrder({
    required String customerName,
    required List<OrderItem> items,
    int estimatedWaitMinutes,
  });

  /// Transitions [orderId] to the new [status] and returns the updated order.
  Future<Order> updateOrderStatus(String orderId, OrderStatus status);

  /// Emits order changes in real time.
  Stream<List<Order>> watchAllOrders();

  /// Emits one order in real time.
  Stream<Order?> watchOrderById(String id);
}
