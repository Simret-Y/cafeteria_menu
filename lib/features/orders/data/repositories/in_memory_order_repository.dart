import 'dart:async';

import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/repositories/order_repository.dart';

/// In-memory implementation of [OrderRepository] for Milestone 1.
///
/// Orders are held in a mutable list that starts empty and is populated
/// via [addOrder] as customers complete checkout. Status updates via
/// [updateStatus] propagate immediately to any subsequent [getAllOrders] call.
class InMemoryOrderRepository implements OrderRepository {
  final List<Order> _orders = [];
  final StreamController<List<Order>> _allOrdersController =
      StreamController<List<Order>>.broadcast();
  final Map<String, StreamController<Order?>> _orderControllers = {};

  List<Order> getAllOrders() => List.unmodifiable(_orders);

  Order? getOrderById(String id) {
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  Order addOrder(Order order) {
    // Avoid duplicate tracking if the same orderId is added twice.
    final exists = _orders.any((o) => o.id == order.id);
    if (!exists) {
      _orders.insert(0, order);
    }
    return _orders.firstWhere((o) => o.id == order.id);
  }

  @override
  Future<Order> createOrder(Order order) async {
    final saved = order.id.isEmpty
        ? order.copyWith(id: 'ORD-${_orders.length + 1}')
        : order;
    final result = addOrder(saved);
    _allOrdersController.add(getAllOrders());
    _orderControllers[saved.id]?.add(result);
    return result;
  }

  @override
  Stream<List<Order>> watchAllOrders() async* {
    yield getAllOrders();
    yield* _allOrdersController.stream;
  }

  @override
  Stream<Order?> watchOrder(String id) async* {
    yield getOrderById(id);
    final controller = _orderControllers.putIfAbsent(
      id,
      () => StreamController<Order?>.broadcast(),
    );
    yield* controller.stream;
  }

  @override
  Future<Order> updateStatus(String id, OrderStatus status) async {
    final index = _orders.indexWhere((o) => o.id == id);
    if (index < 0) {
      throw ArgumentError('No order with id "$id" found.');
    }
    final current = _orders[index].status;
    if (current != status && !current.canTransitionTo(status)) {
      throw StateError(
        'Invalid order transition: ${current.name} to ${status.name}.',
      );
    }
    _orders[index] = _orders[index].copyWith(status: status);
    final updated = _orders[index];
    _allOrdersController.add(getAllOrders());
    _orderControllers[id]?.add(updated);
    return updated;
  }
}
