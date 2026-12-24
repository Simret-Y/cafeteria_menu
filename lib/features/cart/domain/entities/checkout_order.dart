// TEMPORARY INTEGRATION DEPENDENCY (Member 3 — Tinsae Aysheshim):
// Created so Member 2's Checkout screen can build and test independently.
// Reconcile or replace with Tinsae's Order Freezed model once merged.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'order_line_item.dart';

part 'checkout_order.freezed.dart';

/// Supported prototype payment options at checkout.
enum PaymentMethod {
  counter('Pay at Counter'),
  telebirr('Telebirr (Prototype)'),
  cbeBirr('CBE Birr (Prototype)');

  const PaymentMethod(this.label);

  final String label;
}

/// Immutable prototype order confirmation created from checkout.
@freezed
abstract class CheckoutOrder with _$CheckoutOrder {
  const factory CheckoutOrder({
    required String orderId,
    required String userId,
    String? customerName,
    String? phoneNumber,
    String? pickupNote,
    PaymentMethod? paymentMethod,
    required List<OrderLineItem> items,
    required double totalPrice,
    required String status,
    required int estimatedWaitMinutes,
    required String pickupToken,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _CheckoutOrder;

  const CheckoutOrder._();

  String get id => orderId;
}
