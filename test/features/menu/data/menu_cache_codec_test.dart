import 'dart:convert';

import 'package:cafeteria_app/features/menu/data/datasources/menu_cache_codec.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:flutter_test/flutter_test.dart';

const _burger = MenuItem(
  id: 'burger_01',
  name: 'Chicken Burger',
  description: 'Fresh chicken burger',
  price: 250.0,
  imageUrl: null,
  category: 'Fast Food',
  isAvailable: true,
  prepTimeMinutes: 15,
);

void main() {
  group('MenuCacheCodec', () {
    test('round-trips items and savedAt timestamp', () {
      final savedAt = DateTime.utc(2026, 12, 22, 16, 30);
      final encoded = MenuCacheCodec.encode([_burger], savedAt: savedAt);
      final decoded = MenuCacheCodec.decode(encoded);

      expect(decoded, isNotNull);
      expect(decoded!.savedAt, savedAt);
      expect(decoded.items, [_burger]);
    });

    test('accepts preparationTime alias and nullable imageUrl', () {
      final raw = jsonEncode({
        'version': MenuCacheCodec.schemaVersion,
        'savedAt': '2026-12-22T16:30:00Z',
        'items': [
          {
            'id': 'pasta_01',
            'name': 'Pasta',
            'description': 'Tomato basil pasta',
            'price': 180,
            'imageUrl': null,
            'category': 'Meals',
            'isAvailable': true,
            'preparationTime': 12,
          },
        ],
      });

      final decoded = MenuCacheCodec.decode(raw);
      expect(decoded, isNotNull);
      expect(decoded!.items.single.id, 'pasta_01');
      expect(decoded.items.single.price, 180.0);
      expect(decoded.items.single.imageUrl, isNull);
      expect(decoded.items.single.prepTimeMinutes, 12);
    });

    test('returns null on empty, corrupt, or unsupported version payload', () {
      expect(MenuCacheCodec.decode(null), isNull);
      expect(MenuCacheCodec.decode('   '), isNull);
      expect(MenuCacheCodec.decode('{bad-json'), isNull);
      expect(
        MenuCacheCodec.decode(
          jsonEncode({
            'version': 99,
            'savedAt': '2026-12-22T16:30:00Z',
            'items': [],
          }),
        ),
        isNull,
      );
      expect(
        MenuCacheCodec.decode(
          jsonEncode({
            'version': MenuCacheCodec.schemaVersion,
            'savedAt': 'not-a-date',
            'items': [],
          }),
        ),
        isNull,
      );
    });

    test('skips corrupt individual items while keeping valid entries', () {
      final raw = jsonEncode({
        'version': MenuCacheCodec.schemaVersion,
        'savedAt': '2026-12-22T16:30:00Z',
        'items': [
          {'id': 'missing-fields'},
          'not-an-object',
          {
            'id': 'valid_01',
            'name': 'Macchiato',
            'description': 'Fresh espresso with milk',
            'price': 60,
            'imageUrl': null,
            'category': 'Drinks',
            'isAvailable': true,
            'prepTimeMinutes': 4,
          },
        ],
      });

      final decoded = MenuCacheCodec.decode(raw);
      expect(decoded, isNotNull);
      expect(decoded!.items, hasLength(1));
      expect(decoded.items.single.id, 'valid_01');
    });
  });
}
