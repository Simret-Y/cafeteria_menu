import 'package:freezed_annotation/freezed_annotation.dart';
import 'order_item.dart';

part 'order.freezed.dart';

/// The lifecycle status of a customer order.
enum OrderStatus {
  /// Order has been placed but kitchen has not started work.
  placed,

  /// Kitchen is actively preparing the order.
  preparing,

  /// Order is ready for pickup at the counter.
  ready,

  /// Customer has collected the order.
  pickedUp,

  /// Order was cancelled before preparation.
  cancelled,
}

/// Extension helpers for [OrderStatus].
extension OrderStatusLabel on OrderStatus {
  /// Human-readable label shown in the UI.
  String get label {
    switch (this) {
      case OrderStatus.placed:
        return 'Order Placed';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready for Pickup';
      case OrderStatus.pickedUp:
        return 'Picked Up';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  /// Step index used for the status progress stepper (0-based).
  int get stepIndex {
    switch (this) {
      case OrderStatus.placed:
        return 0;
      case OrderStatus.preparing:
        return 1;
      case OrderStatus.ready:
        return 2;
      case OrderStatus.pickedUp:
        return 3;
      case OrderStatus.cancelled:
        return -1;
    }
  }
}

/// A complete customer order.
@freezed
abstract class Order with _$Order {
  const factory Order({
    required String id,
    required String customerName,
    required List<OrderItem> items,
    required OrderStatus status,
    required DateTime createdAt,
    /// Simple fixed estimate in minutes for Milestone 1.
    @Default(10) int estimatedWaitMinutes,
  }) = _Order;

  const Order._();

  /// Total price: sum of all line-item subtotals.
  double get totalPrice =>
      items.fold(0.0, (sum, item) => sum + item.subtotal);

  Map<String, dynamic> toMap() => {
        'customerName': customerName,
        'items': items.map((item) => item.toMap()).toList(),
        'status': status.name,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'estimatedWaitMinutes': estimatedWaitMinutes,
      };

  factory Order.fromMap(String id, Map<String, dynamic> data) {
    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((item) => OrderItem.fromMap(
                  Map<String, dynamic>.from(item),
                ))
            .toList()
        : <OrderItem>[];

    final rawCreatedAt = data['createdAt'];
    final createdAt = rawCreatedAt is String
        ? DateTime.tryParse(rawCreatedAt) ?? DateTime.now()
        : DateTime.now();

    return Order(
      id: id,
      customerName: data['customerName'] as String? ?? '',
      items: items,
      status: OrderStatus.values.firstWhere(
        (status) => status.name == data['status'],
        orElse: () => OrderStatus.placed,
      ),
      createdAt: createdAt,
      estimatedWaitMinutes:
          (data['estimatedWaitMinutes'] as num?)?.toInt() ?? 10,
    );
  }
}
