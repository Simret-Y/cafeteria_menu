import 'package:cafeteria_app/features/cart/data/repositories/in_memory_cart_repository.dart';
import 'package:cafeteria_app/features/cart/domain/entities/checkout_order.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app.dart';

const _availableMeal = MenuItem(
  id: 'meal-1',
  name: 'Chicken Sandwich',
  description: 'Grilled chicken',
  price: 150.0,
  imageUrl: 'sandwich',
  category: 'Meals',
  isAvailable: true,
  prepTimeMinutes: 10,
);

const _unavailableMeal = MenuItem(
  id: 'drink-off',
  name: 'Fresh Mango Juice',
  description: 'Sold out',
  price: 95.0,
  imageUrl: 'juice',
  category: 'Drinks',
  isAvailable: false,
  prepTimeMinutes: 5,
);

void main() {
  group('InMemoryCartRepository behavior', () {
    test('ignores unavailable items and merges duplicate available items', () {
      final repo = InMemoryCartRepository();

      expect(repo.addItem(_unavailableMeal), isEmpty);
      expect(repo.addItem(_availableMeal, quantity: 0), isEmpty);

      repo.addItem(_availableMeal, quantity: 1);
      final updated = repo.addItem(_availableMeal, quantity: 2);

      expect(updated, hasLength(1));
      expect(updated.single.quantity, 3);
      expect(updated.single.lineTotal, 450.0);
    });

    test('decrementing to 0 removes item and clear empties cart', () {
      final repo = InMemoryCartRepository();
      repo.addItem(_availableMeal, quantity: 1);

      expect(repo.updateQuantity(_availableMeal.id, 0), isEmpty);

      repo.addItem(_availableMeal, quantity: 2);
      expect(repo.clear(), isEmpty);
    });

    test('submitOrder throws StateError when cart is empty', () {
      final repo = InMemoryCartRepository();
      expect(
        () => repo.submitOrder(
          customerName: 'Meresiet',
          phoneNumber: '0911223344',
          pickupNote: '',
          paymentMethod: PaymentMethod.counter,
        ),
        throwsStateError,
      );
    });
  });

  group('CartScreen UI flows', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('quick add, increment, remove, and clear update CartScreen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue as Customer'));
      await tester.pumpAndSettle();

      // Quick add first available item from Home.
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open Cart'));
      await tester.pumpAndSettle();

      expect(find.text('Items (1)'), findsOneWidget);
      expect(find.text('150 ETB'), findsOneWidget);

      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pumpAndSettle();

      expect(find.text('Items (2)'), findsOneWidget);
      expect(find.text('300 ETB'), findsOneWidget);

      await tester.tap(find.byTooltip('Decrease quantity'));
      await tester.pumpAndSettle();

      expect(find.text('Items (1)'), findsOneWidget);
      expect(find.text('150 ETB'), findsOneWidget);

      // Decrementing from 1 to 0 removes the item and shows the empty state.
      await tester.tap(find.byTooltip('Decrease quantity'));
      await tester.pumpAndSettle();

      expect(find.text('Your cart is empty'), findsOneWidget);

      // Re-add item and verify explicit Remove item button and Clear action.
      await tester.tap(find.text('Browse Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open Cart'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Remove item'));
      await tester.pumpAndSettle();

      expect(find.text('Your cart is empty'), findsOneWidget);

      await tester.tap(find.text('Browse Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open Cart'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();

      expect(find.text('Your cart is empty'), findsOneWidget);
    });
  });
}
