import 'dart:convert';

import 'package:cafeteria_app/features/cart/data/datasources/cart_storage_codec.dart';
import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:flutter_test/flutter_test.dart';

const _sampleMenuItem = MenuItem(
  id: 'burger_01',
  name: 'Chicken Burger',
  description: 'Fresh chicken burger',
  price: 250.0,
  imageUrl: 'https://cdn.example.com/burger.jpg',
  category: 'Fast Food',
  isAvailable: true,
  prepTimeMinutes: 15,
);

const _sampleNoImageItem = MenuItem(
  id: 'coffee_01',
  name: 'Macchiato',
  description: 'Ethiopian highland espresso',
  price: 60.0,
  imageUrl: null,
  category: 'Drinks',
  isAvailable: true,
  prepTimeMinutes: 4,
);

void main() {
  group('CartStorageCodec', () {
    test('round-trips cart items with image URL and empty image URL', () {
      const items = [
        CartItem(menuItem: _sampleMenuItem, quantity: 2),
        CartItem(menuItem: _sampleNoImageItem, quantity: 1),
      ];

      final encoded = CartStorageCodec.encode(items);
      final decoded = CartStorageCodec.decode(encoded);

      expect(decoded, isNotNull);
      expect(decoded, items);
    });

    test('returns empty list for null or blank storage values', () {
      expect(CartStorageCodec.decode(null), isEmpty);
      expect(CartStorageCodec.decode('   '), isEmpty);
    });

    test('returns null on corrupt JSON or mismatched schema version', () {
      expect(CartStorageCodec.decode('{invalid'), isNull);
      expect(
        CartStorageCodec.decode(jsonEncode({'version': 2, 'items': []})),
        isNull,
      );
      expect(
        CartStorageCodec.decode(jsonEncode({'version': 1, 'items': 'bad'})),
        isNull,
      );
    });

    test('filters out invalid entries and non-positive quantities', () {
      final raw = jsonEncode({
        'version': CartStorageCodec.schemaVersion,
        'items': [
          {
            'quantity': 0,
            'menuItem': {
              'id': 'zero',
              'name': 'Zero Item',
              'description': 'Ignored',
              'price': 50,
              'imageUrl': null,
              'category': 'Meals',
              'isAvailable': true,
              'prepTimeMinutes': 5,
            },
          },
          {
            'quantity': 2,
            'menuItem': {
              'id': 'valid',
              'name': 'Pasta',
              'description': 'Tomato basil pasta',
              'price': 180,
              'imageUrl': null,
              'category': 'Meals',
              'isAvailable': true,
              'preparationTime': 12,
            },
          },
          {'quantity': 1},
        ],
      });

      final decoded = CartStorageCodec.decode(raw);
      expect(decoded, isNotNull);
      expect(decoded, hasLength(1));
      expect(decoded!.single.menuItem.id, 'valid');
      expect(decoded.single.menuItem.price, 180.0);
      expect(decoded.single.menuItem.imageUrl, isNull);
      expect(decoded.single.menuItem.prepTimeMinutes, 12);
      expect(decoded.single.quantity, 2);
    });

    test('encode skips items with non-positive quantities', () {
      const items = [
        CartItem(menuItem: _sampleMenuItem, quantity: 0),
        CartItem(menuItem: _sampleNoImageItem, quantity: 2),
      ];

      final encoded = CartStorageCodec.encode(items);
      final decoded = CartStorageCodec.decode(encoded);

      expect(decoded, isNotNull);
      expect(decoded, hasLength(1));
      expect(decoded!.single.menuItem.id, _sampleNoImageItem.id);
      expect(decoded.single.quantity, 2);
    });
  });
}
