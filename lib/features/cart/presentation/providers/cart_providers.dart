// TEMPORARY INTEGRATION DEPENDENCY (Member 3 — Tinsae Aysheshim):
// Created so Member 2's Cart and Checkout screens can build and test
// independently. Reconcile or replace with Tinsae's cart and order Riverpod
// providers once merged.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/network/api_client_provider.dart';
import '../../data/repositories/api_order_repository.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../data/repositories/in_memory_cart_repository.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/checkout_order.dart';
import '../../domain/repositories/cart_repository.dart';
import '../../domain/repositories/order_repository.dart';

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
    @Default(false) bool isSubmitting,
    String? submissionError,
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

final apiOrderRepositoryProvider = Provider<ApiOrderRepository>(
  (ref) => ApiOrderRepository(ref.watch(apiClientProvider)),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => ref.watch(apiOrderRepositoryProvider),
);

/// Manages cart items, quantities, payment selection, and checkout submission.
class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() {
    final repo = ref.watch(cartRepositoryProvider);
    return CartState(
      items: repo.getItems(),
      placedOrders: repo.getPlacedOrders(),
    );
  }

  void addItem(MenuItem item, {int quantity = 1}) {
    if (state.isSubmitting) return;
    final updated = ref
        .read(cartRepositoryProvider)
        .addItem(item, quantity: quantity);
    state = state.copyWith(items: updated);
  }

  void incrementQuantity(String menuItemId) {
    if (state.isSubmitting) return;
    final current = state.items.firstWhere(
      (entry) => entry.menuItem.id == menuItemId,
    );
    final updated = ref
        .read(cartRepositoryProvider)
        .updateQuantity(menuItemId, current.quantity + 1);
    state = state.copyWith(items: updated);
  }

  void decrementQuantity(String menuItemId) {
    if (state.isSubmitting) return;
    final current = state.items.firstWhere(
      (entry) => entry.menuItem.id == menuItemId,
    );
    final updated = ref
        .read(cartRepositoryProvider)
        .updateQuantity(menuItemId, current.quantity - 1);
    state = state.copyWith(items: updated);
  }

  void removeItem(String menuItemId) {
    if (state.isSubmitting) return;
    final updated = ref.read(cartRepositoryProvider).removeItem(menuItemId);
    state = state.copyWith(items: updated);
  }

  void clearCart() {
    if (state.isSubmitting) return;
    final updated = ref.read(cartRepositoryProvider).clear();
    state = state.copyWith(items: updated);
  }

  void selectPaymentMethod(PaymentMethod method) {
    if (state.isSubmitting) return;
    state = state.copyWith(selectedPaymentMethod: method);
  }

  Future<CheckoutOrder> submitOrder({
    required String customerName,
    required String phoneNumber,
    String pickupNote = '',
  }) {
    if (state.isSubmitting) {
      throw const OrderSubmissionException(
        'An order is already being submitted.',
      );
    }
    if (state.items.isEmpty) {
      throw const OrderSubmissionException(
        'Add an item to your cart before placing an order.',
      );
    }

    final cartItems = List<CartItem>.unmodifiable(state.items);
    state = state.copyWith(isSubmitting: true, submissionError: null);

    return _submitOrder(
      cartItems: cartItems,
      customerName: customerName,
      phoneNumber: phoneNumber,
      pickupNote: pickupNote,
    );
  }

  Future<CheckoutOrder> _submitOrder({
    required List<CartItem> cartItems,
    required String customerName,
    required String phoneNumber,
    required String pickupNote,
  }) async {
    try {
      final order = await ref
          .read(orderRepositoryProvider)
          .submitOrder(
            items: cartItems,
            customerName: customerName,
            phoneNumber: phoneNumber,
            pickupNote: pickupNote,
            paymentMethod: state.selectedPaymentMethod,
          );

      final remainingItems = ref.read(cartRepositoryProvider).clear();
      state = state.copyWith(
        items: remainingItems,
        lastPlacedOrder: order,
        placedOrders: [order, ...state.placedOrders],
        isSubmitting: false,
        submissionError: null,
      );
      return order;
    } on OrderSubmissionException catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        submissionError: error.message,
      );
      rethrow;
    } finally {
      if (state.isSubmitting) {
        state = state.copyWith(isSubmitting: false);
      }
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
