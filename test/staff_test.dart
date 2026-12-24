import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:cafeteria_app/features/orders/data/repositories/in_memory_order_repository.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order_status.dart';
import 'package:cafeteria_app/features/staff/presentation/providers/staff_providers.dart';
import 'package:cafeteria_app/features/staff/presentation/screens/staff_dashboard_screen.dart';
import 'package:cafeteria_app/features/orders/presentation/providers/order_providers.dart';
import 'package:cafeteria_app/features/menu/domain/repositories/menu_repository.dart';
import 'package:cafeteria_app/features/menu/presentation/providers/menu_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Order _order({
  String id = 'ORD-1',
  OrderStatus status = OrderStatus.pending,
}) => Order(
      id: id,
      customerName: 'Test Customer',
      items: [
        CartItem(
          menuItem: const MenuItem(
            id: 'meal-1',
            name: 'Test Meal',
            description: 'Test',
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

class _FakeMenuRepository implements MenuRepository {
  _FakeMenuRepository(this.initialItems);

  final List<MenuItem> initialItems;
  final Map<String, bool> availability = {};

  @override
  Future<List<MenuItem>> fetchMenuItems() async => initialItems;

  @override
  Future<void> updateAvailability(String itemId, bool isAvailable) async {
    availability[itemId] = isAvailable;
  }
}

void main() {
  testWidgets('incoming order appears and status update reaches stream',
      (tester) async {
    final repository = InMemoryOrderRepository();
    await repository.createOrder(_order());
    final container = ProviderContainer(
      overrides: [
        staffOrderRepositoryProvider.overrideWithValue(repository),
        orderRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: StaffDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ORD-1'), findsOneWidget);
    expect(find.text('Test Customer'), findsOneWidget);

    await container
        .read(staffOrderStatusUpdateProvider.notifier)
        .updateStatus('ORD-1', OrderStatus.accepted);

    expect(
      (await repository.watchOrder('ORD-1').first)?.status,
      OrderStatus.accepted,
    );
  });

  test('invalid transition is rejected and terminal states stay terminal',
      () async {
    final repository = InMemoryOrderRepository();
    await repository.createOrder(_order());

    await expectLater(
      repository.updateStatus('ORD-1', OrderStatus.completed),
      throwsStateError,
    );
    await repository.updateStatus('ORD-1', OrderStatus.accepted);
    await repository.updateStatus('ORD-1', OrderStatus.cancelled);

    await expectLater(
      repository.updateStatus('ORD-1', OrderStatus.ready),
      throwsStateError,
    );
  });

  test('QR completion guard is represented by ready-only lifecycle',
      () {
    expect(OrderStatus.pending.canTransitionTo(OrderStatus.completed), isFalse);
    expect(OrderStatus.ready.canTransitionTo(OrderStatus.completed), isTrue);
  });

  test('manager availability update persists and updates customer menu state',
      () async {
    const item = MenuItem(
      id: 'meal-1',
      name: 'Test Meal',
      description: 'Test',
      price: 100,
      category: 'Meals',
      isAvailable: true,
    );
    final repository = _FakeMenuRepository(const [item]);
    final container = ProviderContainer(
      overrides: [
        managerMenuRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    container.read(menuItemsProvider.notifier).addItem(item);
    final saved = await container
        .read(menuAvailabilityUpdateProvider.notifier)
        .updateAvailability(item.id, false);

    expect(saved, isTrue);
    expect(repository.availability[item.id], isFalse);
    expect(
      container.read(menuItemsProvider).single.isAvailable,
      isFalse,
    );
    expect(
      container.read(filteredMenuItemsProvider).single.isAvailable,
      isFalse,
    );
  });
}
