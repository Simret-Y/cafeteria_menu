import 'package:cafeteria_app/features/cart/domain/entities/checkout_order.dart';
import 'package:cafeteria_app/features/cart/domain/entities/order_line_item.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order_status.dart';
import 'package:cafeteria_app/features/orders/domain/repositories/order_repository.dart';
import 'package:cafeteria_app/features/orders/presentation/providers/order_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

CheckoutOrder _order({String id = 'order-1', String status = 'pending'}) =>
    CheckoutOrder(
      orderId: id,
      userId: 'customer-1',
      customerName: 'Customer One',
      phoneNumber: '0911223344',
      pickupNote: '',
      paymentMethod: PaymentMethod.counter,
      items: const [
        OrderLineItem(
          menuItemId: 'meal-1',
          name: 'Sandwich',
          unitPrice: 150,
          quantity: 1,
          subtotal: 150,
        ),
      ],
      totalPrice: 150,
      status: status,
      estimatedWaitMinutes: 10,
      pickupToken: 'ABC123',
      createdAt: DateTime.utc(2026, 12, 23),
      updatedAt: DateTime.utc(2026, 12, 23),
    );

class _FakeOrderManagementRepository implements OrderManagementRepository {
  _FakeOrderManagementRepository(this.orders);

  final List<CheckoutOrder> orders;
  final updatedStatuses = <String>[];

  @override
  Future<List<CheckoutOrder>> getOrders() async => List.unmodifiable(orders);

  @override
  Future<CheckoutOrder> getOrderById(String id) async =>
      orders.firstWhere((order) => order.orderId == id);

  @override
  Future<CheckoutOrder> updateStatus(String id, OrderStatus status) async {
    updatedStatuses.add(status.apiValue);
    final index = orders.indexWhere((order) => order.orderId == id);
    final updated = orders[index].copyWith(
      status: status.apiValue,
      updatedAt: DateTime.utc(2026, 12, 24),
    );
    orders[index] = updated;
    return updated;
  }
}

void main() {
  group('OrderStatus mapping', () {
    test('maps legacy statuses to the API vocabulary', () {
      expect(OrderStatus.fromApi('placed'), OrderStatus.pending);
      expect(OrderStatus.fromApi('pickedup'), OrderStatus.completed);
      expect(OrderStatus.placed.apiValue, 'pending');
    });

    test('preserves the six supported API statuses', () {
      for (final status in [
        OrderStatus.pending,
        OrderStatus.accepted,
        OrderStatus.preparing,
        OrderStatus.ready,
        OrderStatus.completed,
        OrderStatus.cancelled,
      ]) {
        expect(OrderStatus.fromApi(status.apiValue), status);
      }
    });
  });

  group('OrderNotifier', () {
    late _FakeOrderManagementRepository repository;
    late ProviderContainer container;

    setUp(() {
      repository = _FakeOrderManagementRepository([_order()]);
      container = ProviderContainer(
        overrides: [
          orderManagementRepositoryProvider.overrideWithValue(repository),
        ],
      );
    });

    tearDown(() => container.dispose());

    test('loads orders from the management repository', () async {
      final orders = await container.read(orderProvider.future);

      expect(orders.map((order) => order.orderId), ['order-1']);
      expect(
        container.read(latestOrderProvider).asData?.value?.orderId,
        'order-1',
      );
    });

    test(
      'persists status through the repository and updates provider state',
      () async {
        await container.read(orderProvider.future);

        final updated = await container
            .read(orderProvider.notifier)
            .updateStatus('order-1', OrderStatus.preparing);

        expect(repository.updatedStatuses, ['preparing']);
        expect(updated.status, 'preparing');
        expect(
          container.read(orderProvider).asData?.value.single.status,
          'preparing',
        );
      },
    );

    test('fetches individual order details from the repository', () async {
      await container.read(orderProvider.future);

      final order = await container
          .read(orderProvider.notifier)
          .getOrderById('order-1');

      expect(order.pickupToken, 'ABC123');
    });
  });
}
