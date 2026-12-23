// TEMPORARY INTEGRATION DEPENDENCY (Member 3 — Tinsae Aysheshim):
// Created so Member 2's Cart and Checkout screens can build and test
// independently. Reconcile or replace with Tinsae's canonical cart and order
// Riverpod providers once merged.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../menu/domain/entities/menu_item.dart';
import '../../data/datasources/cart_local_data_source.dart';
import '../../data/repositories/in_memory_cart_repository.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/checkout_order.dart';
import '../../domain/repositories/cart_repository.dart';
import '../../../../core/network/api_client_provider.dart';
import '../../data/repositories/api_order_repository.dart';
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

/// Provides the `shared_preferences`-backed [CartLocalDataSource].
final cartLocalDataSourceProvider = Provider<CartLocalDataSource>(
  (ref) => CartLocalDataSource(),
);

/// Tracks the latest cart persistence error, if any.
class CartPersistenceErrorNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setError(String? message) => state = message;

  void clear() => state = null;
}

final cartPersistenceErrorProvider =
    NotifierProvider<CartPersistenceErrorNotifier, String?>(
      CartPersistenceErrorNotifier.new,
    );

/// Manages cart items, quantities, payment selection, local persistence via
/// [CartLocalDataSource], and checkout submission.
class CartNotifier extends Notifier<CartState> {
  Future<void> _writeQueue = Future<void>.value();
  bool _hasMutated = false;
  Future<void>? _hydrationFuture;

  @override
  CartState build() {
    final repo = ref.watch(cartRepositoryProvider);
    _hasMutated = false;
    _writeQueue = Future<void>.value();
    _hydrationFuture = _hydrateFromStorage();
    unawaited(_hydrationFuture);

    return CartState(
      items: repo.getItems(),
      placedOrders: repo.getPlacedOrders(),
    );
  }

  /// Awaits initial restoration of persisted cart items (useful for tests).
  Future<void> waitForHydration() async {
    await (_hydrationFuture ?? Future<void>.value());
  }

  /// Awaits all queued persistence writes (useful for tests).
  Future<void> waitForPersistence() => _writeQueue;

  Future<void> _hydrateFromStorage() async {
    try {
      final restored = await ref.read(cartLocalDataSourceProvider).loadCart();
      if (!ref.mounted || _hasMutated || restored.isEmpty) return;

      final repo = ref.read(cartRepositoryProvider);
      repo.clear();
      for (final entry in restored) {
        if (entry.quantity > 0 && entry.menuItem.isAvailable) {
          repo.addItem(entry.menuItem, quantity: entry.quantity);
        }
      }
      state = state.copyWith(items: repo.getItems());
      ref.read(cartPersistenceErrorProvider.notifier).clear();
    } catch (_) {
      if (!ref.mounted) return;
      ref
          .read(cartPersistenceErrorProvider.notifier)
          .setError('Unable to restore your saved cart.');
    }
  }

  void _enqueuePersist(List<CartItem> items) {
    final snapshot = List<CartItem>.unmodifiable(items);
    _writeQueue = _writeQueue.then((_) async {
      try {
        await ref.read(cartLocalDataSourceProvider).saveCart(snapshot);
        if (ref.mounted) {
          ref.read(cartPersistenceErrorProvider.notifier).clear();
        }
      } catch (_) {
        if (ref.mounted) {
          ref
              .read(cartPersistenceErrorProvider.notifier)
              .setError('Unable to save cart changes.');
        }
      }
    });
  }

  void addItem(MenuItem item, {int quantity = 1}) {
    if (!item.isAvailable || quantity <= 0) return;

    _hasMutated = true;
    final updated = ref
        .read(cartRepositoryProvider)
        .addItem(item, quantity: quantity);
    state = state.copyWith(items: updated);
    _enqueuePersist(updated);
  }

  void incrementQuantity(String menuItemId) {
    final index = state.items.indexWhere(
      (entry) => entry.menuItem.id == menuItemId,
    );
    if (index < 0) return;

    _hasMutated = true;
    final current = state.items[index];
    final updated = ref
        .read(cartRepositoryProvider)
        .updateQuantity(menuItemId, current.quantity + 1);
    state = state.copyWith(items: updated);
    _enqueuePersist(updated);
  }

  void decrementQuantity(String menuItemId) {
    final index = state.items.indexWhere(
      (entry) => entry.menuItem.id == menuItemId,
    );
    if (index < 0) return;

    _hasMutated = true;
    final current = state.items[index];
    final updated = ref
        .read(cartRepositoryProvider)
        .updateQuantity(menuItemId, current.quantity - 1);
    state = state.copyWith(items: updated);
    _enqueuePersist(updated);
  }

  void removeItem(String menuItemId) {
    final exists = state.items.any((entry) => entry.menuItem.id == menuItemId);
    if (!exists) return;

    _hasMutated = true;
    final updated = ref.read(cartRepositoryProvider).removeItem(menuItemId);
    state = state.copyWith(items: updated);
    _enqueuePersist(updated);
  }

  void clearCart() {
    _hasMutated = true;
    final updated = ref.read(cartRepositoryProvider).clear();
    state = state.copyWith(items: updated);
    _enqueuePersist(updated);
  }

  /// Clears the in-memory and persisted cart and waits for storage cleanup.
  Future<void> clearCartAndWait() async {
    clearCart();
    await waitForPersistence();
  }

  /// Stores the backend-confirmed [order] as [CartState.lastPlacedOrder],
  /// clears the in-memory and persisted cart, and waits for storage cleanup.
  Future<void> recordPlacedOrderAndClearCart(CheckoutOrder order) async {
    _hasMutated = true;
    final updatedItems = ref.read(cartRepositoryProvider).clear();
    final updatedOrders = state.placedOrders.any(
      (existing) => existing.orderId == order.orderId,
    )
        ? state.placedOrders
        : [order, ...state.placedOrders];
    state = state.copyWith(
      items: updatedItems,
      lastPlacedOrder: order,
      placedOrders: updatedOrders,
    );
    _enqueuePersist(updatedItems);
    await waitForPersistence();
  }

  void selectPaymentMethod(PaymentMethod method) {
    state = state.copyWith(selectedPaymentMethod: method);
  }

  /// Prototype in-memory order submission kept only for compatibility with
  /// legacy callers. [CheckoutScreen] submits via `OrderApiService`.
  Future<CheckoutOrder> submitOrder({
    required String customerName,
    required String phoneNumber,
    String pickupNote = '',
  }) async {
    if (state.isSubmitting) {
      throw const OrderSubmissionException('An order is already being submitted.');
    }
    if (state.items.isEmpty) {
      throw const OrderSubmissionException('Your cart is empty.');
    }

    state = state.copyWith(isSubmitting: true, submissionError: null);
    try {
      final order = await ref.read(orderRepositoryProvider).submitOrder(
        items: List.unmodifiable(state.items),
        customerName: customerName,
        phoneNumber: phoneNumber,
        pickupNote: pickupNote,
        paymentMethod: state.selectedPaymentMethod,
      );

      final cartRepo = ref.read(cartRepositoryProvider);
      cartRepo.clear();
      _hasMutated = true;
      final remaining = cartRepo.getItems();
      state = state.copyWith(
        items: remaining,
        lastPlacedOrder: order,
        placedOrders: cartRepo.getPlacedOrders(),
        isSubmitting: false,
        submissionError: null,
      );
      _enqueuePersist(remaining);
      return order;
    } catch (error) {
      final message = error is OrderSubmissionException
          ? error.message
          : 'An unexpected error occurred while submitting your order.';
      state = state.copyWith(
        isSubmitting: false,
        submissionError: message,
      );
      rethrow;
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

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => ApiOrderRepository(ref.watch(apiClientProvider)),
);
