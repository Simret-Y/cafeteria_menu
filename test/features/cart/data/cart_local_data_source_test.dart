import 'package:cafeteria_app/features/cart/data/datasources/cart_local_data_source.dart';
import 'package:cafeteria_app/features/cart/data/datasources/cart_storage_codec.dart';
import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sandwich = MenuItem(
  id: 'meal-chicken-sandwich',
  name: 'Chicken Sandwich',
  description: 'Grilled chicken sandwich',
  price: 150.0,
  imageUrl: 'https://cdn.example.com/sandwich.jpg',
  category: 'Meals',
  isAvailable: true,
  prepTimeMinutes: 10,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CartLocalDataSource', () {
    test('persists cart items across fresh data source instances (restart)', () async {
      final writer = CartLocalDataSource();
      await writer.saveCart(const [
        CartItem(menuItem: _sandwich, quantity: 3),
      ]);

      // Simulate app restart with a brand new instance reading from storage.
      final prefs = await SharedPreferences.getInstance();
      final reader = CartLocalDataSource(preferences: prefs);
      final restored = await reader.loadCart();

      expect(restored, hasLength(1));
      expect(restored.single.menuItem.id, 'meal-chicken-sandwich');
      expect(restored.single.quantity, 3);
      expect(restored.single.lineTotal, 450.0);
    });

    test('saving empty cart removes persisted key', () async {
      final prefs = await SharedPreferences.getInstance();
      final dataSource = CartLocalDataSource(preferences: prefs);

      await dataSource.saveCart(const [
        CartItem(menuItem: _sandwich, quantity: 1),
      ]);
      expect(prefs.containsKey(CartStorageCodec.storageKey), isTrue);

      await dataSource.saveCart(const []);
      expect(prefs.containsKey(CartStorageCodec.storageKey), isFalse);
      expect(await dataSource.loadCart(), isEmpty);
    });

    test('clearCart removes persisted items', () async {
      final dataSource = CartLocalDataSource();
      await dataSource.saveCart(const [
        CartItem(menuItem: _sandwich, quantity: 2),
      ]);

      await dataSource.clearCart();
      expect(await dataSource.loadCart(), isEmpty);
    });

    test('recovers cleanly from corrupt JSON and clears bad entry', () async {
      SharedPreferences.setMockInitialValues({
        CartStorageCodec.storageKey: '{not-valid-json',
      });
      final prefs = await SharedPreferences.getInstance();
      final dataSource = CartLocalDataSource(preferences: prefs);

      final items = await dataSource.loadCart();
      expect(items, isEmpty);
      expect(prefs.containsKey(CartStorageCodec.storageKey), isFalse);
    });
  });
}
