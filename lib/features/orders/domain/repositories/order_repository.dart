import '../../../cart/domain/entities/checkout_order.dart';
import '../entities/order_status.dart';

/// Server-backed order operations used by customer and staff screens.
abstract interface class OrderManagementRepository {
  Future<List<CheckoutOrder>> getOrders();

  Future<CheckoutOrder> getOrderById(String id);

  Future<CheckoutOrder> updateStatus(String id, OrderStatus status);
}

class OrderManagementException implements Exception {
  const OrderManagementException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
