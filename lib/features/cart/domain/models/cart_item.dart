import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../menu/domain/models/menu_item.dart';

part 'cart_item.freezed.dart';

/// A single entry in the shopping cart, associating a [MenuItem] with the
/// number of units the customer has requested.
@freezed
abstract class CartItem with _$CartItem {
  const factory CartItem({
    required MenuItem menuItem,
    @Default(1) int quantity,
  }) = _CartItem;

  const CartItem._();

  /// Convenience getter for the line-item total price.
  double get subtotal => menuItem.price * quantity;
}
