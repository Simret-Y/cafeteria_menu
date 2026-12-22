import 'dart:async';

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
  final StreamController<List<Order>> _ordersController =
      StreamController<List<Order>>.broadcast();

  Future<List<Order>> _ordered() async {
    final sorted = [..._orders]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(sorted);
  }

  void _emit() {
    _ordered().then(_ordersController.add);
  }

  @override
  Future<List<Order>> getAllOrders() => _ordered();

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
    _emit();
    return order;
  }

  @override
  Future<Order> updateOrderStatus(String orderId, OrderStatus status) async {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) throw ArgumentError('Order $orderId not found');
    final updated = _orders[index].copyWith(status: status);
    _orders[index] = updated;
    _emit();
    return updated;
  }

  @override
  Stream<List<Order>> watchAllOrders() async* {
    yield await _ordered();
    yield* _ordersController.stream;
  }

  @override
  Stream<Order?> watchOrderById(String id) async* {
    yield await getOrderById(id);
    await for (final orders in _ordersController.stream) {
      yield orders.where((order) => order.id == id).firstOrNull;
    }
  }
}
