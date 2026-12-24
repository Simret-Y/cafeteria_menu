import '../../../orders/data/dtos/create_order_request_dto.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/checkout_order.dart';

/// Maps existing cart items and checkout form fields into the FastAPI
/// [CreateOrderRequestDto] without introducing duplicate domain models.
abstract final class CheckoutOrderRequestMapper {
  /// Builds a [CreateOrderRequestDto] from the active cart and checkout inputs.
  ///
  /// Throws [StateError] when [items] contains no valid positive-quantity items.
  static CreateOrderRequestDto toRequestDto({
    required List<CartItem> items,
    String? customerName,
    String? phoneNumber,
    String? pickupNote,
    PaymentMethod? paymentMethod,
  }) {
    final requestItems = <OrderItemRequestDto>[
      for (final entry in items)
        if (entry.quantity > 0)
          OrderItemRequestDto(
            menuItemId: entry.menuItem.id,
            quantity: entry.quantity,
          ),
    ];

    if (requestItems.isEmpty) {
      throw StateError('Cannot create an order request from an empty cart.');
    }

    return CreateOrderRequestDto(
      items: requestItems,
      customerName: customerName,
      phoneNumber: phoneNumber,
      pickupNote: pickupNote,
      paymentMethod: paymentMethod?.name,
    );
  }
}
