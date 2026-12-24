import '../../cart/domain/entities/cart_item.dart';

class WaitTimeCalculator {
  const WaitTimeCalculator();

  int calculate(List<CartItem> items, {int activeOrderUnits = 0}) {
    final itemUnits = items.fold<int>(
      0,
      (total, item) => total + item.quantity,
    );
    final preparationUnits = items.fold<int>(
      0,
      (total, item) => total + item.quantity * item.menuItem.prepTimeMinutes,
    );

    if (itemUnits == 0) return 0;

    return (preparationUnits + activeOrderUnits * 2).clamp(
      5,
      60,
    );
  }
}
