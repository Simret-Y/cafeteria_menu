import '../entities/cart_item.dart';
import '../entities/checkout_order.dart';

abstract interface class OrderRepository {
  Future<CheckoutOrder> submitOrder({
    required List<CartItem> items,
    required String customerName,
    required String phoneNumber,
    required String pickupNote,
    required PaymentMethod paymentMethod,
  });
}

class OrderSubmissionException implements Exception {
  const OrderSubmissionException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
