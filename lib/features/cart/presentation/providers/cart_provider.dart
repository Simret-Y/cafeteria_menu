import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/cart_item.dart';
import '../../../menu/domain/models/menu_item.dart';

/// Holds the full list of [CartItem]s currently in the customer's cart.
class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => [];

  // ── Mutations ──────────────────────────────────────────────────────────────

  /// Adds [item] to the cart.
  ///
  /// If the item already exists, its quantity is incremented by one.
  void addItem(MenuItem item) {
    final index = state.indexWhere((c) => c.menuItem.id == item.id);
    if (index == -1) {
      state = [...state, CartItem(menuItem: item)];
    } else {
      state = [
        for (final entry in state)
          if (entry.menuItem.id == item.id)
            entry.copyWith(quantity: entry.quantity + 1)
          else
            entry,
      ];
    }
  }

  /// Removes the cart entry for the given [itemId] entirely.
  void removeItem(String itemId) {
    state = state.where((c) => c.menuItem.id != itemId).toList();
  }

  /// Sets the quantity of [itemId] to [quantity].
  ///
  /// Removes the item from the cart when [quantity] reaches zero.
  void updateQuantity(String itemId, int quantity) {
    if (quantity <= 0) {
      removeItem(itemId);
      return;
    }
    state = [
      for (final entry in state)
        if (entry.menuItem.id == itemId)
          entry.copyWith(quantity: quantity)
        else
          entry,
    ];
  }

  /// Empties the cart (called after a successful order is placed).
  void clearCart() => state = [];

  // ── Computed ───────────────────────────────────────────────────────────────

  /// The sum of every line-item subtotal.
  double get totalPrice =>
      state.fold(0.0, (sum, item) => sum + item.subtotal);

  /// The total number of individual units in the cart (sum of quantities).
  int get totalItems =>
      state.fold(0, (sum, item) => sum + item.quantity);
}

/// The primary cart provider.  Exposes a [CartNotifier] backed by a
/// [List<CartItem>] state.
final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(
  CartNotifier.new,
);

/// Derived provider: total price of everything in the cart.
final cartTotalProvider = Provider<double>((ref) {
  final notifier = ref.watch(cartProvider.notifier);
  ref.watch(cartProvider); // rebuild when cart changes
  return notifier.totalPrice;
});

/// Derived provider: total number of items (sum of all quantities).
final cartItemCountProvider = Provider<int>((ref) {
  final notifier = ref.watch(cartProvider.notifier);
  ref.watch(cartProvider);
  return notifier.totalItems;
});
