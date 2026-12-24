// TEMPORARY INTEGRATION DEPENDENCY (Member 3 — Tinsae Aysheshim):
// Created so Member 2's Cart and Checkout screens can build and test
// independently. Reconcile or replace with Tinsae's cart and order Riverpod
// providers once merged.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../menu/domain/entities/menu_item.dart';
import '../../data/repositories/in_memory_cart_repository.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/checkout_order.dart';
import '../../domain/repositories/cart_repository.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../orders/domain/entities/order_status.dart';
import '../../../orders/presentation/providers/order_providers.dart';

part 'cart_providers.freezed.dart';

/// Immutable state for the customer cart and checkout flow.
@freezed
abstract class CartState with _$CartState {
  const CartState._();

  const factory CartState({
    @Default([]) List<CartItem> items,
    @Default(PaymentMethod.counter) PaymentMethod selectedPaymentMethod,
    CheckoutOrder? lastPlacedOrder,
    @Default([]) List<CheckoutOrder> placedOrders,
  }) = _CartState;

  double get totalPrice =>
      items.fold<double>(0, (sum, item) => sum + item.lineTotal);

  int get totalItemCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  int get estimatedWaitMinutes {
    if (items.isEmpty) return 0;
    final maxPrep = items.fold<int>(
      5,
      (maxTime, item) => item.menuItem.prepTimeMinutes > maxTime
          ? item.menuItem.prepTimeMinutes
          : maxTime,
    );
    return maxPrep + 5;
  }
}

/// Provides the active [CartRepository] implementation.
final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => InMemoryCartRepository(),
);

/// Manages cart items, quantities, payment selection, and checkout submission.
class CartNotifier extends Notifier<CartState> {
  bool _isSubmitting = false;

  @override
  CartState build() {
    final repo = ref.watch(cartRepositoryProvider);
    return CartState(
      items: repo.getItems(),
      placedOrders: repo.getPlacedOrders(),
    );
  }

  void addItem(MenuItem item, {int quantity = 1}) {
    final updated = ref
        .read(cartRepositoryProvider)
        .addItem(item, quantity: quantity);
    state = state.copyWith(items: updated);
  }

  void incrementQuantity(String menuItemId) {
    final current = state.items.firstWhere(
      (entry) => entry.menuItem.id == menuItemId,
    );
    final updated = ref
        .read(cartRepositoryProvider)
        .updateQuantity(menuItemId, current.quantity + 1);
    state = state.copyWith(items: updated);
  }

  void decrementQuantity(String menuItemId) {
    final current = state.items.firstWhere(
      (entry) => entry.menuItem.id == menuItemId,
    );
    final updated = ref
        .read(cartRepositoryProvider)
        .updateQuantity(menuItemId, current.quantity - 1);
    state = state.copyWith(items: updated);
  }

  void removeItem(String menuItemId) {
    final updated = ref.read(cartRepositoryProvider).removeItem(menuItemId);
    state = state.copyWith(items: updated);
  }

  void clearCart() {
    final updated = ref.read(cartRepositoryProvider).clear();
    state = state.copyWith(items: updated);
  }

  void selectPaymentMethod(PaymentMethod method) {
    state = state.copyWith(selectedPaymentMethod: method);
  }

  Future<Order> submitOrder({
    required String customerName,
    required String phoneNumber,
    String pickupNote = '',
  }) async {
    if (_isSubmitting) {
      throw StateError('An order submission is already in progress.');
    }

    final auth = ref.read(authProvider);
    if (auth.uid == null || auth.role != UserRole.customer) {
      throw StateError('Please sign in as a customer to place an order.');
    }
    if (state.items.isEmpty) {
      throw StateError('Your cart is empty.');
    }

    _isSubmitting = true;
    try {
      final order = Order(
        id: '',
        customerName: customerName,
        items: List<CartItem>.from(state.items),
        totalPrice: state.totalPrice,
        estimatedWaitMinutes: state.estimatedWaitMinutes,
        createdAt: DateTime.now(),
        status: OrderStatus.pending,
        userId: auth.uid,
        phoneNumber: phoneNumber,
        pickupNote: pickupNote,
        paymentMethod: state.selectedPaymentMethod.name,
      );

      final createdOrder = await ref
          .read(orderRepositoryProvider)
          .createOrder(order);

      final cartRepository = ref.read(cartRepositoryProvider);
      final updatedItems = cartRepository.clear();
      state = state.copyWith(
        items: updatedItems,
        lastPlacedOrder: null,
        placedOrders: cartRepository.getPlacedOrders(),
      );
      return createdOrder;
    } finally {
      _isSubmitting = false;
    }
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);

/// Derived cart total price in ETB.
final cartTotalProvider = Provider<double>(
  (ref) => ref.watch(cartProvider).totalPrice,
);

/// Derived total count of units currently in the cart.
final cartItemCountProvider = Provider<int>(
  (ref) => ref.watch(cartProvider).totalItemCount,
);
