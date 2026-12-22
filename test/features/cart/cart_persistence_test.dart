import 'package:cafeteria_app/features/cart/data/datasources/cart_local_data_source.dart';
import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/cart/presentation/providers/cart_providers.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  });
}
