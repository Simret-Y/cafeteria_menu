import 'package:uuid/uuid.dart';
import '../../domain/models/order.dart';
import '../../domain/models/order_item.dart';
import '../../domain/repositories/order_repository.dart';
import '../sample_order_data.dart';

/// In-memory implementation of [OrderRepository].
///
/// Orders are stored in a mutable list that starts pre-seeded with
/// [sampleOrders].  State changes (status updates, new orders) are reflected
/// immediately in the same list so that all Riverpod providers that depend on
/// this repository see consistent data.
class InMemoryOrderRepository implements OrderRepository {
  final List<Order> _orders = List.from(sampleOrders);
  final _uuid = const Uuid();

  @override
  Future<List<Order>> getAllOrders() async {
    // Return newest first.
    final sorted = [..._orders]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(sorted);
  }

  @override
  Future<Order?> getOrderById(String id) async {
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Order> createOrder({
    required String customerName,
    required List<OrderItem> items,
    int estimatedWaitMinutes = 10,
  }) async {
    final order = Order(
      id: 'ORD-${_uuid.v4().substring(0, 6).toUpperCase()}',
      customerName: customerName,
      items: items,
      status: OrderStatus.placed,
      createdAt: DateTime.now(),
      estimatedWaitMinutes: estimatedWaitMinutes,
    );
    _orders.add(order);
    return order;
  }

  @override
  Future<Order> updateOrderStatus(String orderId, OrderStatus status) async {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw ArgumentError('Order $orderId not found');
    }
    final updated = _orders[index].copyWith(status: status);
    _orders[index] = updated;
    return updated;
  }
}
