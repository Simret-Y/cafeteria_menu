import 'package:cafeteria_app/features/cart/domain/models/cart_item.dart';
import 'package:cafeteria_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:cafeteria_app/features/menu/domain/models/menu_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

/// Creates a [ProviderContainer] and disposes it after the test.
ProviderContainer makeContainer() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container;
}

const _chicken = MenuItem(
  id: 'menu-004',
  name: 'Grilled Chicken Rice Bowl',
  description: 'Test item',
  price: 85.00,
  category: MenuCategory.lunch,
);

const _coffee = MenuItem(
  id: 'menu-012',
  name: 'Ethiopian Coffee',
  description: 'Test item',
  price: 20.00,
  category: MenuCategory.drink,
);

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('CartNotifier', () {
    test('initial cart is empty', () {
      final container = makeContainer();
      final cart = container.read(cartProvider);
      expect(cart, isEmpty);
    });

    test('addItem adds a new CartItem with quantity 1', () {
      final container = makeContainer();
      container.read(cartProvider.notifier).addItem(_chicken);

      final cart = container.read(cartProvider);
      expect(cart.length, 1);
      expect(cart.first.menuItem.id, _chicken.id);
      expect(cart.first.quantity, 1);
    });

    test('addItem increments quantity when item already exists', () {
      final container = makeContainer();
      final notifier = container.read(cartProvider.notifier);

      notifier.addItem(_chicken);
      notifier.addItem(_chicken);

      final cart = container.read(cartProvider);
      expect(cart.length, 1);
      expect(cart.first.quantity, 2);
    });

    test('addItem keeps distinct items separate', () {
      final container = makeContainer();
      final notifier = container.read(cartProvider.notifier);

      notifier.addItem(_chicken);
      notifier.addItem(_coffee);

      final cart = container.read(cartProvider);
      expect(cart.length, 2);
    });

    test('removeItem deletes the entry for the given id', () {
      final container = makeContainer();
      final notifier = container.read(cartProvider.notifier);

      notifier.addItem(_chicken);
      notifier.addItem(_coffee);
      notifier.removeItem(_chicken.id);

      final cart = container.read(cartProvider);
      expect(cart.length, 1);
      expect(cart.first.menuItem.id, _coffee.id);
    });

    test('removeItem on unknown id leaves cart unchanged', () {
      final container = makeContainer();
      final notifier = container.read(cartProvider.notifier);

      notifier.addItem(_chicken);
      notifier.removeItem('nonexistent');

      expect(container.read(cartProvider).length, 1);
    });

    test('updateQuantity changes quantity correctly', () {
      final container = makeContainer();
      final notifier = container.read(cartProvider.notifier);

      notifier.addItem(_chicken);
      notifier.updateQuantity(_chicken.id, 5);

      final item = container.read(cartProvider).first;
      expect(item.quantity, 5);
    });

    test('updateQuantity with 0 removes item', () {
      final container = makeContainer();
      final notifier = container.read(cartProvider.notifier);

      notifier.addItem(_chicken);
      notifier.updateQuantity(_chicken.id, 0);

      expect(container.read(cartProvider), isEmpty);
    });

    test('updateQuantity with negative value removes item', () {
      final container = makeContainer();
      final notifier = container.read(cartProvider.notifier);

      notifier.addItem(_chicken);
      notifier.updateQuantity(_chicken.id, -1);

      expect(container.read(cartProvider), isEmpty);
    });

    test('clearCart empties all items', () {
      final container = makeContainer();
      final notifier = container.read(cartProvider.notifier);

      notifier.addItem(_chicken);
      notifier.addItem(_coffee);
      notifier.clearCart();

      expect(container.read(cartProvider), isEmpty);
    });

    group('totalPrice', () {
      test('is 0 for empty cart', () {
        final container = makeContainer();
        expect(container.read(cartTotalProvider), 0.0);
      });

      test('sums price × quantity for all items', () {
        final container = makeContainer();
        final notifier = container.read(cartProvider.notifier);

        notifier.addItem(_chicken); // 85.00
        notifier.addItem(_coffee); // 20.00
        notifier.updateQuantity(_coffee.id, 3); // 20 × 3 = 60

        // Expected: 85.00 + 60.00 = 145.00
        expect(container.read(cartTotalProvider), 145.00);
      });
    });

    group('totalItems', () {
      test('is 0 for empty cart', () {
        final container = makeContainer();
        expect(container.read(cartItemCountProvider), 0);
      });

      test('sums all quantities', () {
        final container = makeContainer();
        final notifier = container.read(cartProvider.notifier);

        notifier.addItem(_chicken); // qty 1
        notifier.addItem(_chicken); // qty 2
        notifier.addItem(_coffee); // qty 1

        expect(container.read(cartItemCountProvider), 3);
      });
    });

    group('CartItem.subtotal', () {
      test('calculates price × quantity', () {
        const item = CartItem(menuItem: _chicken, quantity: 3);
        expect(item.subtotal, 85.00 * 3);
      });
    });
  });
}
