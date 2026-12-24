import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../cart/domain/entities/cart_item.dart';
import 'order_status.dart';

part 'order.freezed.dart';

@freezed
abstract class Order with _$Order {
  const factory Order({
    required String id,
    required String customerName,
    required List<CartItem> items,
    required double totalPrice,
    required int estimatedWaitMinutes,
    required DateTime createdAt,
    @Default(OrderStatus.pending) OrderStatus status,
    String? userId,
    String? pickupToken,
    String? phoneNumber,
    String? pickupNote,
    @Default('counter') String paymentMethod,
    DateTime? updatedAt,
  }) = _Order;

  const Order._();

  double get totalAmount => totalPrice;

  Map<String, dynamic> toFirestore() => {
    'customerName': customerName,
    'userId': userId,
    'items': items.map((item) => item.toJson()).toList(),
    'totalAmount': totalPrice,
    'totalPrice': totalPrice,
    'status': status.name,
    'estimatedWaitMinutes': estimatedWaitMinutes,
    'pickupToken': pickupToken,
    'phoneNumber': phoneNumber,
    'pickupNote': pickupNote,
    'paymentMethod': paymentMethod,
    'createdAt': createdAt.toUtc(),
    'updatedAt': (updatedAt ?? DateTime.now()).toUtc(),
  };
}
