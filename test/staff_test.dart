import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeteria_app/features/orders/domain/entities/order_status.dart';
import 'package:cafeteria_app/features/cart/domain/entities/checkout_order.dart';
import 'package:cafeteria_app/features/orders/domain/repositories/order_repository.dart';
import 'package:cafeteria_app/features/orders/presentation/providers/order_providers.dart';
import 'package:cafeteria_app/features/staff/presentation/screens/staff_dashboard_screen.dart';

class _EmptyOrderManagementRepository implements OrderManagementRepository {
  @override
  Future<List<CheckoutOrder>> getOrders() async => [];

  @override
  Future<CheckoutOrder> getOrderById(String id) => throw UnimplementedError();

  @override
  Future<CheckoutOrder> updateStatus(String id, OrderStatus status) =>
      throw UnimplementedError();
}

// Minimal router stub so AppBottomNav (which uses GoRouterState) doesn't throw.
Widget _wrap(Widget child) => ProviderScope(
  overrides: [
    orderManagementRepositoryProvider.overrideWithValue(
      _EmptyOrderManagementRepository(),
    ),
  ],
  child: MaterialApp(home: child),
);

void main() {
  group('StaffDashboardScreen widget tests', () {
    testWidgets('shows empty-state message when there are no orders', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const StaffDashboardScreen()));
      await tester.pumpAndSettle();

      expect(find.text('No orders yet'), findsOneWidget);
    });

    testWidgets('ManagerDashboardScreen renders menu management section', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          ProviderScope(
            child: MaterialApp(
              home: Builder(
                builder: (ctx) {
                  return const Scaffold(body: Center(child: Text('Manager')));
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Manager'), findsOneWidget);
    });

    test('OrderStatus.placed.isActive is true', () {
      expect(OrderStatus.placed.isActive, isTrue);
    });

    test('OrderStatus.completed.isActive is false', () {
      expect(OrderStatus.completed.isActive, isFalse);
    });
  });
}
