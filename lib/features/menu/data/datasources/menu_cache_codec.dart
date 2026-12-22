import 'dart:convert';

import '../../domain/entities/menu_item.dart';

/// Cached menu snapshot with the timestamp it was saved.
class CachedMenuSnapshot {
  const CachedMenuSnapshot({
    required this.savedAt,
    required this.items,
  });

  final DateTime savedAt;
  final List<MenuItem> items;
}

/// Pure-Dart JSON codec for caching [MenuItem] lists locally (e.g., via
/// `shared_preferences`) to support fast startup and offline fallback.
abstract final class MenuCacheCodec {
  static const String storageKey = 'cafeteria_menu_cache_v1';
  static const int schemaVersion = 1;

  /// Encodes [items] and [savedAt] into a versioned JSON payload.
  static String encode(List<MenuItem> items, {DateTime? savedAt}) {
    final timestamp = (savedAt ?? DateTime.now()).toUtc().toIso8601String();
    return jsonEncode({
      'version': schemaVersion,
      'savedAt': timestamp,
      'items': [
        for (final item in items)
          {
            'id': item.id,
            'name': item.name,
            'description': item.description,
            'price': item.price,
            'imageUrl': item.imageUrl?.isNotEmpty == true
                ? item.imageUrl
                : item.remoteImageUrl,
            'category': item.category,
            'isAvailable': item.isAvailable,
            'prepTimeMinutes': item.prepTimeMinutes,
          },
      ],
    });
  }

  /// Decodes a cached menu JSON payload.
  ///
  /// Returns `null` when [rawJson] is empty, corrupt, or uses an unsupported
  /// schema version.
  static CachedMenuSnapshot? decode(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['version'] != schemaVersion) return null;

      final rawSavedAt = decoded['savedAt'];
      final rawItems = decoded['items'];
      if (rawSavedAt is! String || rawItems is! List) return null;

      final savedAt = DateTime.tryParse(rawSavedAt);
      if (savedAt == null) return null;

      final items = <MenuItem>[];
      for (final entry in rawItems) {
        final item = _parseItem(entry);
        if (item != null) {
          items.add(item);
        }
      }

      return CachedMenuSnapshot(
        savedAt: savedAt,
        items: List.unmodifiable(items),
      );
    } on FormatException {
      return null;
    }
  }

  static MenuItem? _parseItem(dynamic entry) {
    if (entry is! Map<String, dynamic>) return null;

    final id = entry['id'];
    final name = entry['name'];
    final description = entry['description'];
    final price = entry['price'];
    final imageUrl = entry['imageUrl'];
    final category = entry['category'];
    final isAvailable = entry['isAvailable'];
    final prepTime = entry['prepTimeMinutes'] ?? entry['preparationTime'];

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
    return MenuItem(
      id: id,
      name: name,
      description: description,
      price: price.toDouble(),
      imageUrl: (imageUrl as String?) ?? '',
      category: category,
      isAvailable: isAvailable,
      prepTimeMinutes: prepTime,
    );
  }
}
