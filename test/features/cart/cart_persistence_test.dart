import 'package:cafeteria_app/features/cart/data/datasources/cart_local_data_source.dart';
import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/cart/presentation/providers/cart_providers.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app.dart';

class _FailingCartLocalDataSource extends CartLocalDataSource {
  _FailingCartLocalDataSource({
    this.failLoad = false,
    this.failSave = false,
    super.preferences,
  });

  bool failLoad;
  bool failSave;

  @override
  Future<List<CartItem>> loadCart() async {
    if (failLoad) {
      throw Exception('Simulated storage read failure');
    }
    return super.loadCart();
  }

  @override
  Future<void> saveCart(List<CartItem> items) async {
    if (failSave) {
      throw Exception('Simulated storage write failure');
    }
    return super.saveCart(items);
  }
}

const _burger = MenuItem(
  id: 'burger_01',
  name: 'Chicken Burger',
  description: 'Fresh chicken burger',
  price: 250,
  imageUrl: '',
  category: 'Meals',
  isAvailable: true,
  prepTimeMinutes: 15,
);

const _soldOut = MenuItem(
  id: 'juice_01',
  name: 'Mango Juice',
  description: 'Unavailable',
  price: 95,
  imageUrl: '',
  category: 'Drinks',
  isAvailable: false,
  prepTimeMinutes: 5,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Cart persistence & safety (Task 2)', () {
    test('persists cart across fresh ProviderContainer (restart)', () async {
      final prefs = await SharedPreferences.getInstance();
      final dataSource = CartLocalDataSource(preferences: prefs);

      final firstContainer = ProviderContainer(
        overrides: [
          cartLocalDataSourceProvider.overrideWithValue(dataSource),
        ],
      );
      addTearDown(firstContainer.dispose);

      final notifier1 = firstContainer.read(cartProvider.notifier);
      await notifier1.waitForHydration();
      notifier1.addItem(_burger, quantity: 2);
      notifier1.incrementQuantity(_burger.id);
      await notifier1.waitForPersistence();

      expect(firstContainer.read(cartItemCountProvider), 3);

      // Simulate restart with a brand new container and data source instance.
      final restartedContainer = ProviderContainer(
        overrides: [
          cartLocalDataSourceProvider.overrideWithValue(
            CartLocalDataSource(preferences: prefs),
          ),
        ],
      );
      addTearDown(restartedContainer.dispose);

      final notifier2 = restartedContainer.read(cartProvider.notifier);
      await notifier2.waitForHydration();

      expect(restartedContainer.read(cartItemCountProvider), 3);
      expect(restartedContainer.read(cartTotalProvider), 750.0);

      await notifier2.clearCartAndWait();
      expect(restartedContainer.read(cartProvider).items, isEmpty);
      expect(await dataSource.loadCart(), isEmpty);
    });

    test('blocks unavailable items and safely ignores unknown IDs', () async {
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          cartLocalDataSourceProvider.overrideWithValue(
            CartLocalDataSource(preferences: prefs),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(cartProvider.notifier);
      await notifier.waitForHydration();

      notifier.addItem(_soldOut, quantity: 2);
      notifier.addItem(_burger, quantity: 0);
      notifier.incrementQuantity('does-not-exist');
      notifier.decrementQuantity('does-not-exist');
      notifier.removeItem('does-not-exist');
      await notifier.waitForPersistence();

      expect(container.read(cartProvider).items, isEmpty);
    });

    test('early mutation is not overwritten by delayed hydration', () async {
      final prefs = await SharedPreferences.getInstance();
      final seeded = CartLocalDataSource(preferences: prefs);
      await seeded.saveCart(const [
        CartItem(menuItem: _burger, quantity: 5),
      ]);

      final container = ProviderContainer(
        overrides: [
          cartLocalDataSourceProvider.overrideWithValue(
            CartLocalDataSource(preferences: prefs),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(cartProvider.notifier);
      // Mutate immediately before awaiting hydration.
      notifier.addItem(_burger, quantity: 1);
      await notifier.waitForHydration();
      await notifier.waitForPersistence();

      expect(container.read(cartItemCountProvider), 1);
    });

    test('sets persistence error when saveCart fails and clears on recovery', () async {
      final prefs = await SharedPreferences.getInstance();
      final failing = _FailingCartLocalDataSource(
        preferences: prefs,
        failSave: true,
      );

      final container = ProviderContainer(
        overrides: [
          cartLocalDataSourceProvider.overrideWithValue(failing),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(cartProvider.notifier);
      await notifier.waitForHydration();

      notifier.addItem(_burger, quantity: 1);
      await notifier.waitForPersistence();

      expect(
        container.read(cartPersistenceErrorProvider),
        'Unable to save cart changes.',
      );
      // In-memory cart still keeps the user's item.
      expect(container.read(cartItemCountProvider), 1);

      failing.failSave = false;
      notifier.incrementQuantity(_burger.id);
      await notifier.waitForPersistence();

      expect(container.read(cartPersistenceErrorProvider), isNull);
      expect(container.read(cartItemCountProvider), 2);
    });

    test('sets persistence error when loadCart fails on hydration', () async {
      final prefs = await SharedPreferences.getInstance();
      final failing = _FailingCartLocalDataSource(
        preferences: prefs,
        failLoad: true,
      );

      final container = ProviderContainer(
        overrides: [
          cartLocalDataSourceProvider.overrideWithValue(failing),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(cartProvider.notifier);
      await notifier.waitForHydration();

      expect(
        container.read(cartPersistenceErrorProvider),
        'Unable to restore your saved cart.',
      );
      expect(container.read(cartProvider).items, isEmpty);
    });

    testWidgets('CartScreen displays and dismisses cart persistence error banner', (
      WidgetTester tester,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      final failing = _FailingCartLocalDataSource(
        preferences: prefs,
        failSave: true,
      );

      await tester.pumpWidget(
        buildTestApp(cartLocalDataSource: failing),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue as Customer'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open Cart'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('cart_persistence_error_banner')),
        findsOneWidget,
      );
      expect(find.text('Unable to save cart changes.'), findsOneWidget);

      await tester.tap(find.byTooltip('Dismiss storage warning'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('cart_persistence_error_banner')),
        findsNothing,
      );
    });
  });
}
