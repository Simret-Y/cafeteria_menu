import '../models/order.dart';

/// Calculates an estimated pickup wait in minutes.
///
/// The estimate combines queued line items and active order load, with a
/// minimum for every newly placed order. Status updates reduce the remaining
/// wait instead of treating it as a fixed total.
class EstimatedWaitTimeCalculator {
  const EstimatedWaitTimeCalculator();

  int calculate({
    required List<Order> activeOrders,
    required int newOrderItemQuantity,
  }) {
    final activeItemQuantity = activeOrders
        .where((order) =>
            order.status == OrderStatus.placed ||
            order.status == OrderStatus.preparing)
        .fold<int>(
          0,
          (sum, order) => sum +
              order.items.fold<int>(
                0,
                (itemSum, item) => itemSum + item.quantity,
              ),
        );

    final totalUnits = activeItemQuantity + newOrderItemQuantity;
    return (totalUnits * 2).clamp(5, 60);
  }

  int forExistingOrder({
    required Order order,
    required DateTime now,
  }) {
    switch (order.status) {
      case OrderStatus.placed:
        return calculate(
          activeOrders: [order],
          newOrderItemQuantity: 0,
        );
      case OrderStatus.preparing:
        final elapsed = now.difference(order.createdAt).inMinutes;
        final original = order.estimatedWaitMinutes;
        final remaining = original - elapsed;
        return remaining.clamp(1, 60);
      case OrderStatus.ready:
      case OrderStatus.pickedUp:
      case OrderStatus.cancelled:
        return 0;
    }
  }
}
