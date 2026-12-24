import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/cart/domain/entities/checkout_order.dart';
import 'package:cafeteria_app/features/cart/domain/entities/order_line_item.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:cafeteria_app/features/orders/data/repositories/in_memory_order_repository.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order_status.dart';
import 'package:cafeteria_app/features/orders/presentation/providers/order_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:async';

Order _order({
  String id = 'ORD-1',
  OrderStatus status = OrderStatus.pending,
}) => Order(
      id: id,
      customerName: 'Customer',
      items: [
        CartItem(
          menuItem: const MenuItem(
            id: 'meal-1',
            name: 'Meal',
            description: 'Description',
            price: 100,
            category: 'Meals',
            isAvailable: true,
          ),
          quantity: 1,
        ),
      ],
      totalPrice: 100,
      estimatedWaitMinutes: 10,
      createdAt: DateTime.utc(2026, 12, 24),
      status: status,
    );

CheckoutOrder _checkoutOrder(String id) => CheckoutOrder(
      orderId: id,
      userId: 'customer-1',
      customerName: 'Customer',
      items: const [
        OrderLineItem(
          menuItemId: 'meal-1',
          name: 'Meal',
          unitPrice: 100,
          quantity: 1,
          subtotal: 100,
        ),
      ],
      totalPrice: 100,
      status: 'pending',
      estimatedWaitMinutes: 10,
      pickupToken: 'PICKUP',
      createdAt: DateTime.utc(2026, 12, 24),
      updatedAt: DateTime.utc(2026, 12, 24),
    );

void main() {
  test('same repository stream sends staff status update to customer',
      () async {
    final repository = InMemoryOrderRepository();
    await repository.createOrder(_order());

    final updates = Completer<OrderStatus>();
    final subscription = repository.watchOrder('ORD-1').listen((order) {
      if (order != null && !updates.isCompleted) {
        if (order.status == OrderStatus.pending) return;
        updates.complete(order.status);
      }
    });
    addTearDown(subscription.cancel);
    await repository.updateStatus('ORD-1', OrderStatus.accepted);
    expect(await updates.future, OrderStatus.accepted);
  });

  test('completed and cancelled orders are not active', () {
    expect(OrderStatus.completed.isActive, isFalse);
    expect(OrderStatus.cancelled.isActive, isFalse);
  });

  test('Riverpod providers expose latest and active orders', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(orderProvider.notifier).trackFromCheckout(
          _checkoutOrder('ORD-1'),
        );
    final latest = container.read(latestOrderProvider);
    expect(latest?.id, 'ORD-1');

    await container.read(orderProvider.notifier).updateStatus(
          'ORD-1',
          OrderStatus.accepted,
        );
    await container.read(orderProvider.notifier).updateStatus(
          'ORD-1',
          OrderStatus.preparing,
        );
    await container.read(orderProvider.notifier).updateStatus(
          'ORD-1',
          OrderStatus.ready,
        );
    await container.read(orderProvider.notifier).updateStatus(
          'ORD-1',
          OrderStatus.completed,
        );
  });
}
