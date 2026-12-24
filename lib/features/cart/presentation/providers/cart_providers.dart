// TEMPORARY INTEGRATION DEPENDENCY (Member 3 — Tinsae Aysheshim):
// Created so Member 2's Cart and Checkout screens can build and test
// independently. Reconcile or replace with Tinsae's cart and order Riverpod
// providers once merged.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/network/api_client_provider.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../data/repositories/in_memory_cart_repository.dart';
import '../../data/datasources/cart_local_data_source.dart';
import '../../data/repositories/api_order_repository.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/checkout_order.dart';
import '../../domain/entities/order_line_item.dart';
import '../../domain/repositories/cart_repository.dart';
import '../../domain/repositories/order_repository.dart';
import '../../../orders/data/datasources/order_api_service.dart';
import '../../../orders/data/dtos/create_order_request_dto.dart';
import '../../../orders/presentation/providers/order_api_providers.dart';
import '../../../orders/presentation/providers/order_providers.dart';
import '../../../../core/network/api_exception.dart';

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

final cartLocalDataSourceProvider = Provider<CartLocalDataSource>(
  (_) => CartLocalDataSource(),
);

final cartPersistenceErrorProvider =
    NotifierProvider<CartPersistenceErrorNotifier, String?>(
      CartPersistenceErrorNotifier.new,
    );

class CartPersistenceErrorNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setError(String? value) => state = value;
  void clear() => state = null;
}

final apiOrderRepositoryProvider = Provider<ApiOrderRepository>(
  (ref) => ApiOrderRepository(ref.watch(apiClientProvider)),
);

class OrderApiCartRepository implements OrderRepository {
  const OrderApiCartRepository(this.service);
  final OrderApiService service;

  @override
  Future<CheckoutOrder> submitOrder({
    required List<CartItem> items,
    required String customerName,
    required String phoneNumber,
    required String pickupNote,
    required PaymentMethod paymentMethod,
  }) async {
    try {
      final response = await service.createOrder(
        CreateOrderRequestDto(
          items: [
            for (final item in items)
              OrderItemRequestDto(
                menuItemId: item.menuItem.id,
                quantity: item.quantity,
              ),
          ],
          customerName: customerName,
          phoneNumber: phoneNumber,
          pickupNote: pickupNote,
          paymentMethod: paymentMethod.name,
        ),
      );
      return CheckoutOrder(
        orderId: response.id,
        userId: response.userId,
        customerName: response.customerName,
        phoneNumber: response.phoneNumber,
        pickupNote: response.pickupNote,
        paymentMethod: PaymentMethod.values
            .where((method) => method.name == response.paymentMethod)
            .firstOrNull,
        items: [
          for (final item in response.items)
            OrderLineItem(
              menuItemId: item.menuItemId,
              name: item.name,
              unitPrice: item.unitPrice,
              quantity: item.quantity,
              subtotal: item.subtotal,
            ),
        ],
        totalPrice: response.totalAmount,
        status: response.status,
        estimatedWaitMinutes: response.estimatedWaitMinutes,
        pickupToken: response.pickupToken,
        createdAt: response.createdAt,
        updatedAt: response.updatedAt,
      );
    } on ApiException catch (error) {
      throw OrderSubmissionException(
        _orderErrorMessage(error),
        statusCode: error.statusCode,
      );
    } on FormatException catch (error) {
      throw OrderSubmissionException(
        'The cafeteria service returned an invalid order response: $error',
      );
    }
  }

  static String _orderErrorMessage(ApiException error) {
    switch (error.statusCode) {
      case 404:
        return 'A menu item in this order no longer exists. Refresh the menu and review your cart.';
      case 400:
        return error.message.isNotEmpty
            ? error.message
            : 'The order could not be submitted.';
      case 409:
        return error.message.isNotEmpty
            ? error.message
            : 'One or more items are no longer available. Update your cart and try again.';
      case 401:
        return 'Please sign in again before placing an order.';
      case 422:
        return 'The order details were rejected. Please review your cart and try again.';
      case final statusCode? when statusCode >= 500:
        return 'The cafeteria service is temporarily unavailable. Please try again.';
    }
    if (error.type == ApiErrorType.network ||
        error.type == ApiErrorType.timeout) {
      return 'Could not reach the cafeteria service. Check your connection and try again.';
    }
    return 'The order could not be submitted. Please try again.';
  }
}

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderApiCartRepository(ref.watch(orderApiServiceProvider)),
);

/// Manages cart items, quantities, payment selection, and checkout submission.
class CartNotifier extends Notifier<CartState> {
  Future<void>? _hydrationFuture;
  Future<void>? _persistenceFuture;

  @override
  CartState build() {
    final cartRepository = ref.watch(cartRepositoryProvider);
    final initial = CartState(
      items: cartRepository.getItems(),
      placedOrders: cartRepository.getPlacedOrders(),
    );
    _hydrationFuture = _hydrate(cartRepository);
    return initial;
  }

  Future<void> _hydrate(CartRepository cartRepository) async {
    try {
      final mutationSnapshot =
          List<CartItem>.from(cartRepository.getItems());
      final items = await ref
          .read(cartLocalDataSourceProvider)
          .loadCart();
      if (items.isNotEmpty) {
        final mutated =
            cartRepository.getItems().length != mutationSnapshot.length ||
            cartRepository
                .getItems()
                .any((item) => !mutationSnapshot.contains(item));
        if (mutated) {
          ref.read(cartPersistenceErrorProvider.notifier).clear();
          return;
        }
        cartRepository.clear();
        for (final item in items) {
          cartRepository.addItem(item.menuItem, quantity: item.quantity);
        }
        state = state.copyWith(items: cartRepository.getItems());
      }
      ref.read(cartPersistenceErrorProvider.notifier).clear();
    } catch (_) {
      ref
          .read(cartPersistenceErrorProvider.notifier)
          .setError('Unable to restore your saved cart.');
    }
  }

  Future<void> waitForHydration() async =>
      _hydrationFuture ?? Future<void>.value();

  Future<void> waitForPersistence() async =>
      _persistenceFuture ?? Future<void>.value();

  Future<void> _persist(CartRepository repository) async {
    try {
      await ref
          .read(cartLocalDataSourceProvider)
          .saveCart(repository.getItems());
      ref.read(cartPersistenceErrorProvider.notifier).clear();
    } catch (_) {
      ref
          .read(cartPersistenceErrorProvider.notifier)
          .setError('Unable to save cart changes.');
    }
  }

  void addItem(MenuItem item, {int quantity = 1}) {
    if (state.isSubmitting) return;
    final updated = ref
        .read(cartRepositoryProvider)
        .addItem(item, quantity: quantity);
    state = state.copyWith(items: updated);
    _persistenceFuture = _persist(ref.read(cartRepositoryProvider));
  }

  void incrementQuantity(String menuItemId) {
    if (state.isSubmitting) return;
    final matches =
        state.items.where((entry) => entry.menuItem.id == menuItemId);
    if (matches.isEmpty) return;
    final current = matches.first;
    final updated = ref
        .read(cartRepositoryProvider)
        .updateQuantity(menuItemId, current.quantity + 1);
    state = state.copyWith(items: updated);
    _persistenceFuture = _persist(ref.read(cartRepositoryProvider));
  }

  void decrementQuantity(String menuItemId) {
    if (state.isSubmitting) return;
    final matches =
        state.items.where((entry) => entry.menuItem.id == menuItemId);
    if (matches.isEmpty) return;
    final current = matches.first;
    final updated = ref
        .read(cartRepositoryProvider)
        .updateQuantity(menuItemId, current.quantity - 1);
    state = state.copyWith(items: updated);
    _persistenceFuture = _persist(ref.read(cartRepositoryProvider));
  }

  void removeItem(String menuItemId) {
    if (state.isSubmitting) return;
    final updated = ref.read(cartRepositoryProvider).removeItem(menuItemId);
    state = state.copyWith(items: updated);
    _persistenceFuture = _persist(ref.read(cartRepositoryProvider));
  }

  void clearCart() {
    if (state.isSubmitting) return;
    final updated = ref.read(cartRepositoryProvider).clear();
    state = state.copyWith(items: updated);
    _persistenceFuture = _persist(ref.read(cartRepositoryProvider));
  }

  Future<void> clearCartAndWait() async {
    clearCart();
    await waitForPersistence();
  }

  void clearSubmissionError() {
    state = state.copyWith(submissionError: null);
  }

  void selectPaymentMethod(PaymentMethod method) {
    if (state.isSubmitting) return;
    state = state.copyWith(selectedPaymentMethod: method);
  }

  Future<CheckoutOrder> submitOrder({
    required String customerName,
    required String phoneNumber,
    String pickupNote = '',
  }) async {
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
    try {
      final order = await ref.read(orderRepositoryProvider).submitOrder(
            items: cartItems,
            customerName: customerName,
            phoneNumber: phoneNumber,
            pickupNote: pickupNote,
            paymentMethod: state.selectedPaymentMethod,
          );
      final cartRepository = ref.read(cartRepositoryProvider);
      final updatedItems = cartRepository.clear();
      state = state.copyWith(
        items: updatedItems,
        lastPlacedOrder: order,
        placedOrders: [order, ...state.placedOrders],
        isSubmitting: false,
        submissionError: null,
      );
      ref.read(orderProvider.notifier).trackFromCheckout(order);
      _persistenceFuture = _persist(cartRepository);
      await _persistenceFuture;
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
