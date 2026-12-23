import 'dart:async';

import 'package:cafeteria_app/features/cart/data/repositories/in_memory_cart_repository.dart';
import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/cart/domain/entities/checkout_order.dart';
import 'package:cafeteria_app/features/cart/domain/entities/order_line_item.dart';
import 'package:cafeteria_app/features/cart/domain/repositories/order_repository.dart';
import 'package:cafeteria_app/features/cart/presentation/providers/cart_providers.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

CartItem _cartItem() => const CartItem(
  menuItem: MenuItem(
    id: 'burger_01',
    name: 'Chicken Burger',
    description: 'Fresh chicken burger',
    price: 250,
    imageUrl: '',
    category: 'Fast Food',
    isAvailable: true,
    prepTimeMinutes: 15,
  ),
  quantity: 2,
);

CheckoutOrder _order() {
  final now = DateTime.utc(2026, 12, 22, 18);
  return CheckoutOrder(
    orderId: 'order_a1b2c3',
    userId: 'anonymous',
    customerName: 'Customer One',
    phoneNumber: '0911223344',
    pickupNote: '',
    paymentMethod: PaymentMethod.counter,
    items: const [
      OrderLineItem(
        menuItemId: 'burger_01',
        name: 'Chicken Burger',
        unitPrice: 250,
        quantity: 2,
        subtotal: 500,
      ),
    ],
    totalPrice: 500,
    status: 'pending',
    estimatedWaitMinutes: 15,
    pickupToken: 'R4X9QW',
    createdAt: now,
    updatedAt: now,
  );
}

class _FakeOrderRepository implements OrderRepository {
  _FakeOrderRepository(this._submit);

  final Future<CheckoutOrder> Function() _submit;
  int calls = 0;
  List<CartItem>? submittedItems;

  @override
  Future<CheckoutOrder> submitOrder({
    required List<CartItem> items,
    required String customerName,
    required String phoneNumber,
    required String pickupNote,
    required PaymentMethod paymentMethod,
  }) {
    calls++;
    submittedItems = items;
    return _submit();
  }
}

ProviderContainer _container({
  required InMemoryCartRepository cartRepository,
  required OrderRepository orderRepository,
}) {
  return ProviderContainer(
    overrides: [
      cartRepositoryProvider.overrideWithValue(cartRepository),
      orderRepositoryProvider.overrideWithValue(orderRepository),
    ],
  );
}

void main() {
  test('clears the cart only after order creation succeeds', () async {
    final cartRepository = InMemoryCartRepository();
    final orderRepository = _FakeOrderRepository(() async => _order());
    final container = _container(
      cartRepository: cartRepository,
      orderRepository: orderRepository,
    );
    addTearDown(container.dispose);
    final notifier = container.read(cartProvider.notifier);
    notifier.addItem(_cartItem().menuItem, quantity: 2);

    final order = await notifier.submitOrder(
      customerName: 'Customer One',
      phoneNumber: '0911223344',
    );

    expect(order.orderId, 'order_a1b2c3');
    expect(orderRepository.submittedItems!.single.quantity, 2);
    expect(cartRepository.getItems(), isEmpty);
    expect(container.read(cartProvider).items, isEmpty);
    expect(container.read(cartProvider).lastPlacedOrder, order);
  });

  test(
    'preserves the cart and exposes a useful error when submission fails',
    () async {
      final cartRepository = InMemoryCartRepository();
      final orderRepository = _FakeOrderRepository(
        () async => throw const OrderSubmissionException(
          'One or more items are no longer available.',
          statusCode: 409,
        ),
      );
      final container = _container(
        cartRepository: cartRepository,
        orderRepository: orderRepository,
      );
      addTearDown(container.dispose);
      final notifier = container.read(cartProvider.notifier);
      notifier.addItem(_cartItem().menuItem, quantity: 2);

      await expectLater(
        notifier.submitOrder(
          customerName: 'Customer One',
          phoneNumber: '0911223344',
        ),
        throwsA(isA<OrderSubmissionException>()),
      );

      expect(cartRepository.getItems(), hasLength(1));
      expect(container.read(cartProvider).items.single.quantity, 2);
      expect(container.read(cartProvider).isSubmitting, isFalse);
      expect(
        container.read(cartProvider).submissionError,
        contains('no longer available'),
      );
    },
  );

  test(
    'prevents a second order submission while the first is pending',
    () async {
      final response = Completer<CheckoutOrder>();
      final cartRepository = InMemoryCartRepository();
      final orderRepository = _FakeOrderRepository(() => response.future);
      final container = _container(
        cartRepository: cartRepository,
        orderRepository: orderRepository,
      );
      addTearDown(container.dispose);
      final notifier = container.read(cartProvider.notifier);
      notifier.addItem(_cartItem().menuItem, quantity: 2);

      final firstSubmission = notifier.submitOrder(
        customerName: 'Customer One',
        phoneNumber: '0911223344',
      );
      expect(container.read(cartProvider).isSubmitting, isTrue);

      await expectLater(
        Future<CheckoutOrder>.sync(
          () => notifier.submitOrder(
            customerName: 'Customer One',
            phoneNumber: '0911223344',
          ),
        ),
        throwsA(isA<OrderSubmissionException>()),
      );
      expect(orderRepository.calls, 1);

      response.complete(_order());
      await firstSubmission;
      expect(cartRepository.getItems(), isEmpty);
    },
  );
}
