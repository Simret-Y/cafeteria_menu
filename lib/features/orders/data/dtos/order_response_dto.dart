// PENDING VERIFICATION: Target Order API response format agreed with Simret.
// The FastAPI Order API is not yet implemented/verified. Re-verify all keys,
// nullability, and timestamp formats against the live backend before release.
//
// Intentionally has NO `toDomain()` mapper yet to avoid creating a duplicate
// Order model before Tinsae merges the canonical Order / OrderItem entities.

/// Line item returned inside a full `POST /orders` or `GET /orders/{id}` body.
class OrderItemResponseDto {
  const OrderItemResponseDto({
    required this.menuItemId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
  });

  factory OrderItemResponseDto.fromJson(Map<String, dynamic> json) {
    return OrderItemResponseDto(
      menuItemId: _requireString(json, 'menuItemId', 'order item'),
      name: _requireString(json, 'name', 'order item'),
      unitPrice: _requireNum(json, 'unitPrice', 'order item').toDouble(),
      quantity: _requireInt(json, 'quantity', 'order item'),
      subtotal: _requireNum(json, 'subtotal', 'order item').toDouble(),
    );
  }

  final String menuItemId;
  final String name;
  final double unitPrice;
  final int quantity;
  final double subtotal;
}

/// Full order response from `POST /orders` (HTTP 201) and `GET /orders/{id}`.
class OrderResponseDto {
  const OrderResponseDto({
    required this.id,
    required this.userId,
    required this.customerName,
    required this.phoneNumber,
    required this.pickupNote,
    required this.paymentMethod,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.estimatedWaitMinutes,
    required this.pickupToken,
    required this.createdAt,
    required this.updatedAt,
  });

  factory OrderResponseDto.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Order "items" must be a list.');
    }

    return OrderResponseDto(
      id: _requireString(json, 'id', 'order'),
      userId: _requireString(json, 'userId', 'order'),
      customerName: _optionalString(json, 'customerName', 'order'),
      phoneNumber: _optionalString(json, 'phoneNumber', 'order'),
      pickupNote: _optionalString(json, 'pickupNote', 'order'),
      paymentMethod: _optionalString(json, 'paymentMethod', 'order'),
      items: rawItems.map((entry) {
        if (entry is! Map<String, dynamic>) {
          throw const FormatException('Each order item must be a JSON object.');
        }
        return OrderItemResponseDto.fromJson(entry);
      }).toList(),
      totalAmount: _requireNum(json, 'totalAmount', 'order').toDouble(),
      status: _requireString(json, 'status', 'order'),
      estimatedWaitMinutes: _requireInt(json, 'estimatedWaitMinutes', 'order'),
      pickupToken: _requireString(json, 'pickupToken', 'order'),
      createdAt: _requireDateTime(json, 'createdAt', 'order'),
      updatedAt: _requireDateTime(json, 'updatedAt', 'order'),
    );
  }

  static const Set<String> knownStatuses = {
    'pending',
    'accepted',
    'preparing',
    'ready',
    'completed',
    'cancelled',
  };

  final String id;
  final String userId;
  final String? customerName;
  final String? phoneNumber;
  final String? pickupNote;
  final String? paymentMethod;
  final List<OrderItemResponseDto> items;
  final double totalAmount;
  final String status;
  final int estimatedWaitMinutes;
  final String pickupToken;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// Summary order item returned inside `GET /orders` (`{"items": [...]}`).
class OrderSummaryResponseDto {
  const OrderSummaryResponseDto({
    required this.id,
    required this.userId,
    required this.totalAmount,
    required this.status,
    required this.estimatedWaitMinutes,
    required this.pickupToken,
    required this.createdAt,
    required this.updatedAt,
  });

  factory OrderSummaryResponseDto.fromJson(Map<String, dynamic> json) {
    return OrderSummaryResponseDto(
      id: _requireString(json, 'id', 'order summary'),
      userId: _requireString(json, 'userId', 'order summary'),
      totalAmount: _requireNum(json, 'totalAmount', 'order summary').toDouble(),
      status: _requireString(json, 'status', 'order summary'),
      estimatedWaitMinutes: _requireInt(
        json,
        'estimatedWaitMinutes',
        'order summary',
      ),
      pickupToken: _requireString(json, 'pickupToken', 'order summary'),
      createdAt: _requireDateTime(json, 'createdAt', 'order summary'),
      updatedAt: _requireDateTime(json, 'updatedAt', 'order summary'),
    );
  }

  final String id;
  final String userId;
  final double totalAmount;
  final String status;
  final int estimatedWaitMinutes;
  final String pickupToken;
  final DateTime createdAt;
  final DateTime updatedAt;
}

String _requireString(
  Map<String, dynamic> json,
  String key,
  String contextLabel,
) {
  final value = json[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('$contextLabel "$key" must be a non-empty string.');
  }
  return value;
}

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String contextLabel,
) {
  final value = json[key];
  if (value != null && value is! String) {
    throw FormatException('$contextLabel "$key" must be a string or null.');
  }
  return value as String?;
}

num _requireNum(
  Map<String, dynamic> json,
  String key,
  String contextLabel,
) {
  final value = json[key];
  if (value is! num) {
    throw FormatException('$contextLabel "$key" must be a number.');
  }
  return value;
}

int _requireInt(
  Map<String, dynamic> json,
  String key,
  String contextLabel,
) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('$contextLabel "$key" must be an integer.');
  }
  return value;
}

DateTime _requireDateTime(
  Map<String, dynamic> json,
  String key,
  String contextLabel,
) {
  final raw = _requireString(json, key, contextLabel);
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    throw FormatException('$contextLabel "$key" must be a valid ISO-8601 date.');
  }
  return parsed;
}
