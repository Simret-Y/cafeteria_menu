import 'dart:convert';

import '../../../menu/domain/entities/menu_item.dart';
import '../../domain/entities/cart_item.dart';

/// Pure-Dart JSON codec for persisting [CartItem] snapshots locally.
///
/// Stores a self-contained snapshot of each [MenuItem] so the cart can be
/// restored immediately across app restarts before the menu API responds.
/// Prices and availability are re-verified server-side by `POST /orders`.
abstract final class CartStorageCodec {
  static const String storageKey = 'cafeteria_cart_v1';
  static const int schemaVersion = 1;

  /// Encodes [items] into a versioned JSON string.
  static String encode(List<CartItem> items) {
    final payload = <String, dynamic>{
      'version': schemaVersion,
      'items': [
        for (final item in items)
          if (item.quantity > 0)
            {
              'quantity': item.quantity,
              'menuItem': {
                'id': item.menuItem.id,
                'name': item.menuItem.name,
                'description': item.menuItem.description,
                'price': item.menuItem.price,
                'imageUrl': item.menuItem.imageUrl?.isNotEmpty == true
                    ? item.menuItem.imageUrl
                    : item.menuItem.remoteImageUrl,
                'category': item.menuItem.category,
                'isAvailable': item.menuItem.isAvailable,
                'prepTimeMinutes': item.menuItem.prepTimeMinutes,
              },
            },
      ],
    };
    return jsonEncode(payload);
  }

  /// Decodes a persisted JSON string back into [CartItem]s.
  ///
  /// Returns `null` when [rawJson] is corrupt or uses an unsupported schema
  /// version so callers can clear the bad entry and fall back to an empty cart.
  /// Returns an empty list when [rawJson] is `null` or blank.
  static List<CartItem>? decode(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return const [];
    }

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['version'] != schemaVersion) return null;

      final rawItems = decoded['items'];
      if (rawItems is! List) return null;

      final items = <CartItem>[];
      for (final entry in rawItems) {
        final parsed = _parseEntry(entry);
        if (parsed != null) {
          items.add(parsed);
        }
      }
      return List.unmodifiable(items);
    } on FormatException {
      return null;
    }
  }

  static CartItem? _parseEntry(dynamic entry) {
    if (entry is! Map<String, dynamic>) return null;

    final quantity = entry['quantity'];
    final rawMenu = entry['menuItem'];
    if (quantity is! int || quantity <= 0) return null;
    if (rawMenu is! Map<String, dynamic>) return null;

    final id = rawMenu['id'];
    final name = rawMenu['name'];
    final description = rawMenu['description'];
    final price = rawMenu['price'];
    final imageUrl = rawMenu['imageUrl'];
    final category = rawMenu['category'];
    final isAvailable = rawMenu['isAvailable'];
    final prepTime = rawMenu['prepTimeMinutes'] ?? rawMenu['preparationTime'];

    if (id is! String || id.isEmpty) return null;
    if (name is! String || name.isEmpty) return null;
    if (description is! String) return null;
    if (price is! num || price < 0) return null;
    if (imageUrl != null && imageUrl is! String) return null;
    if (category is! String || category.isEmpty) return null;
    if (isAvailable is! bool) return null;
    if (prepTime is! int || prepTime < 0) return null;

    // TEMPORARY COMPATIBILITY WORKAROUND:
    // `imageUrl ?? ''` preserves compatibility with the existing temporary
    // non-nullable `MenuItem` stub. Keep `String?` once Tinsae's canonical
    // `MenuItem` model is integrated.
    return CartItem(
      menuItem: MenuItem(
        id: id,
        name: name,
        description: description,
        price: price.toDouble(),
        imageUrl: (imageUrl as String?) ?? '',
        category: category,
        isAvailable: isAvailable,
        prepTimeMinutes: prepTime,
      ),
      quantity: quantity,
    );
  }
}
