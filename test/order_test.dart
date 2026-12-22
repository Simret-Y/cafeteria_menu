import 'package:cafeteria_app/features/cart/domain/models/cart_item.dart';
import 'package:cafeteria_app/features/menu/domain/models/menu_item.dart';
import 'package:cafeteria_app/features/orders/data/repositories/in_memory_order_repository.dart';
import 'package:cafeteria_app/features/orders/domain/models/order.dart';
import 'package:cafeteria_app/features/orders/domain/models/order_item.dart';
import 'package:cafeteria_app/features/orders/domain/services/estimated_wait_time_calculator.dart';
import 'package:cafeteria_app/features/orders/presentation/providers/order_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

ProviderContainer makeContainer() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container;
}

const _chicken = MenuItem(
  id: 'menu-004',
  name: 'Grilled Chicken Rice Bowl',
  description: 'Test',
  price: 85.00,
  category: MenuCategory.lunch,
);

const _coffee = MenuItem(
  id: 'menu-012',
  name: 'Ethiopian Coffee',
  description: 'Test',
  price: 20.00,
  category: MenuCategory.drink,
);

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('InMemoryOrderRepository', () {
    late InMemoryOrderRepository repo;

    setUp(() {
      repo = InMemoryOrderRepository();
    });

    test('getAllOrders returns sample orders on initial load', () async {
      final orders = await repo.getAllOrders();
      // Sample data contains 3 pre-seeded orders.
      expect(orders.length, greaterThanOrEqualTo(3));
    });

    test('getAllOrders returns most-recent first', () async {
      final orders = await repo.getAllOrders();
      for (int i = 0; i < orders.length - 1; i++) {
        expect(
          orders[i].createdAt.isAfter(orders[i + 1].createdAt) ||
              orders[i].createdAt.isAtSameMomentAs(orders[i + 1].createdAt),
          isTrue,
          reason:
              'Order at index $i should be as recent or more recent than index ${i + 1}',
        );
      }
    });

    test('createOrder adds a new order with status placed', () async {
      final items = [
        OrderItem(menuItem: _chicken, quantity: 2),
        OrderItem(menuItem: _coffee, quantity: 1),
      ];

      final order = await repo.createOrder(
        customerName: 'Tinsae A.',
        items: items,
        estimatedWaitMinutes: 10,
      );

      expect(order.status, OrderStatus.placed);
      expect(order.customerName, 'Tinsae A.');
      expect(order.items.length, 2);
    });

    test('createOrder assigns a unique ID', () async {
      final order1 = await repo.createOrder(
        customerName: 'Customer 1',
        items: [OrderItem(menuItem: _chicken, quantity: 1)],
      );
      final order2 = await repo.createOrder(
        customerName: 'Customer 2',
        items: [OrderItem(menuItem: _coffee, quantity: 1)],
      );

      expect(order1.id, isNot(order2.id));
    });

    test('createOrder new order appears in getAllOrders', () async {
      final beforeCount = (await repo.getAllOrders()).length;

      await repo.createOrder(
        customerName: 'New Customer',
        items: [OrderItem(menuItem: _chicken, quantity: 1)],
      );

      final afterCount = (await repo.getAllOrders()).length;
      expect(afterCount, beforeCount + 1);
    });

    test('getOrderById returns correct order', () async {
      final created = await repo.createOrder(
        customerName: 'Find Me',
        items: [OrderItem(menuItem: _chicken, quantity: 1)],
      );

      final found = await repo.getOrderById(created.id);
      expect(found, isNotNull);
      expect(found!.customerName, 'Find Me');
    });

    test('getOrderById returns null for unknown id', () async {
      final result = await repo.getOrderById('nonexistent-id');
      expect(result, isNull);
    });

    test('updateOrderStatus changes status and returns updated order',
        () async {
      final created = await repo.createOrder(
        customerName: 'Status Test',
        items: [OrderItem(menuItem: _chicken, quantity: 1)],
      );
      expect(created.status, OrderStatus.placed);

      final updated =
          await repo.updateOrderStatus(created.id, OrderStatus.preparing);
      expect(updated.status, OrderStatus.preparing);
    });

    test('updateOrderStatus is reflected in getAllOrders', () async {
      final created = await repo.createOrder(
        customerName: 'Reflect Test',
        items: [OrderItem(menuItem: _coffee, quantity: 1)],
      );

      await repo.updateOrderStatus(created.id, OrderStatus.ready);

      final all = await repo.getAllOrders();
      final found = all.firstWhere((o) => o.id == created.id);
      expect(found.status, OrderStatus.ready);
    });

    test('updateOrderStatus throws for unknown orderId', () async {
      expect(
        () => repo.updateOrderStatus('bad-id', OrderStatus.ready),
        throwsArgumentError,
      );
    });
  });

  group('Order model', () {
    test('totalPrice sums all line subtotals', () async {
      final order = Order(
        id: 'TEST-001',
        customerName: 'Test',
        items: [
          OrderItem(menuItem: _chicken, quantity: 2), // 170
          OrderItem(menuItem: _coffee, quantity: 3), // 60
        ],
        status: OrderStatus.placed,
        createdAt: DateTime.now(),
      );

      expect(order.totalPrice, 230.00);
    });

    test('OrderItem.subtotal equals price × quantity', () {
      final item = OrderItem(menuItem: _chicken, quantity: 4);
      expect(item.subtotal, 85.00 * 4);
    });
  });

  group('OrderStatus helpers', () {
    test('label returns human-readable string', () {
      expect(OrderStatus.placed.label, 'Order Placed');
      expect(OrderStatus.preparing.label, 'Preparing');
      expect(OrderStatus.ready.label, 'Ready for Pickup');
      expect(OrderStatus.pickedUp.label, 'Picked Up');
      expect(OrderStatus.cancelled.label, 'Cancelled');
    });

    test('stepIndex is -1 for cancelled', () {
      expect(OrderStatus.cancelled.stepIndex, -1);
    });

    test('stepIndex is ascending for active statuses', () {
      expect(OrderStatus.placed.stepIndex,
          lessThan(OrderStatus.preparing.stepIndex));
      expect(OrderStatus.preparing.stepIndex,
          lessThan(OrderStatus.ready.stepIndex));
      expect(
          OrderStatus.ready.stepIndex, lessThan(OrderStatus.pickedUp.stepIndex));
    });
  });

  group('OrderNotifier (Riverpod)', () {
    test('createOrder from CartItems adds order to state', () async {
      final container = makeContainer();
      final notifier = container.read(orderProvider.notifier);

      final cartItems = [
        CartItem(menuItem: _chicken, quantity: 1),
        CartItem(menuItem: _coffee, quantity: 2),
      ];

      final newOrder = await notifier.createOrder(
        cartItems: cartItems,
        customerName: 'Riverpod Test',
      );

      expect(newOrder.customerName, 'Riverpod Test');
      expect(newOrder.status, OrderStatus.placed);

      // Order should appear in state.
      final state = await container.read(orderProvider.future);
      expect(state.any((o) => o.id == newOrder.id), isTrue);
    });

    test('updateStatus changes order status in Riverpod state', () async {
      final container = makeContainer();
      final notifier = container.read(orderProvider.notifier);

      final created = await notifier.createOrder(
        cartItems: [CartItem(menuItem: _chicken, quantity: 1)],
        customerName: 'Status Update Test',
      );

      await notifier.updateStatus(created.id, OrderStatus.preparing);

      final state = await container.read(orderProvider.future);
      final found = state.firstWhere((o) => o.id == created.id);
      expect(found.status, OrderStatus.preparing);
    });
  });

  group('EstimatedWaitTimeCalculator', () {
    test('calculates a minimum wait for a small new order', () {
      const calculator = EstimatedWaitTimeCalculator();
      expect(
        calculator.calculate(activeOrders: const [], newOrderItemQuantity: 1),
        5,
      );
    });

    test('increases wait based on active order item quantity', () {
      const calculator = EstimatedWaitTimeCalculator();
      final active = Order(
        id: 'ACTIVE',
        customerName: 'Customer',
        items: [OrderItem(menuItem: _chicken, quantity: 4)],
        status: OrderStatus.preparing,
        createdAt: DateTime.now(),
      );
      expect(
        calculator.calculate(
          activeOrders: [active],
          newOrderItemQuantity: 2,
        ),
        12,
      );
    });

    test('caps estimated wait at 60 minutes', () {
      const calculator = EstimatedWaitTimeCalculator();
      final active = Order(
        id: 'ACTIVE',
        customerName: 'Customer',
        items: [OrderItem(menuItem: _chicken, quantity: 40)],
        status: OrderStatus.placed,
        createdAt: DateTime.now(),
      );
      expect(
        calculator.calculate(
          activeOrders: [active],
          newOrderItemQuantity: 20,
        ),
        60,
      );
    });
  });
}
