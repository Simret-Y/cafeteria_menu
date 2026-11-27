import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../menu/domain/models/menu_item.dart';

part 'order_item.freezed.dart';

/// A single line in a customer order.
///
/// Stores a snapshot of the [MenuItem] at the time of ordering so that the
/// order remains correct even if the menu is later updated.
@freezed
abstract class OrderItem with _$OrderItem {
  const factory OrderItem({
    required MenuItem menuItem,
    required int quantity,
  }) = _OrderItem;

  const OrderItem._();

  /// Pre-calculated subtotal for this line item.
  double get subtotal => menuItem.price * quantity;
}
