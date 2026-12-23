// PENDING VERIFICATION: Target Order API request format agreed with Simret.
// Re-verify against the live FastAPI Order API once implemented and tested.

/// Single line item inside a `POST /orders` request payload.
class OrderItemRequestDto {
  const OrderItemRequestDto({
    required this.menuItemId,
    required this.quantity,
  });

  final String menuItemId;
  final int quantity;

  Map<String, dynamic> toJson() => {
    'menuItemId': menuItemId,
    'quantity': quantity,
  };
}

/// Request payload for `POST /orders`.
///
/// The backend computes prices, totals, availability checks, pickup token,
/// and estimated waiting time.
class CreateOrderRequestDto {
  const CreateOrderRequestDto({
    required this.items,
    this.customerName,
    this.phoneNumber,
    this.pickupNote,
    this.paymentMethod,
  });

  static const Set<String> allowedPaymentMethods = {
    'counter',
    'telebirr',
    'cbeBirr',
  };

  final List<OrderItemRequestDto> items;
  final String? customerName;
  final String? phoneNumber;
  final String? pickupNote;

  /// Optional preference: `counter`, `telebirr`, or `cbeBirr`.
  final String? paymentMethod;

  Map<String, dynamic> toJson() {
    final payload = <String, dynamic>{
      'items': [for (final item in items) item.toJson()],
    };

    _putIfPresent(payload, 'customerName', customerName);
    _putIfPresent(payload, 'phoneNumber', phoneNumber);
    _putIfPresent(payload, 'pickupNote', pickupNote);
    _putIfPresent(payload, 'paymentMethod', paymentMethod);

    return payload;
  }

  static void _putIfPresent(
    Map<String, dynamic> target,
    String key,
    String? value,
  ) {
    final trimmed = value?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      target[key] = trimmed;
    }
  }
}
