import '../entities/order.dart';
import '../entities/order_status.dart';

abstract interface class OrderRepository {
  Future<Order> createOrder(Order order);

  Stream<List<Order>> watchAllOrders();

  Stream<Order?> watchOrder(String id);

  Future<Order> updateStatus(String id, OrderStatus status);
}
