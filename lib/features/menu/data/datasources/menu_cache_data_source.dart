import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/menu_item.dart';
import 'menu_cache_codec.dart';

/// Local cache data source for cafeteria menu items using `shared_preferences`.
///
/// Serves as an offline fallback behind [MenuApiService] when the FastAPI
/// backend is unreachable.
class MenuCacheDataSource {
  MenuCacheDataSource({
    this._preferences,
    this.storageKey = MenuCacheCodec.storageKey,
  });

  SharedPreferences? _preferences;
  final String storageKey;

  Future<SharedPreferences> _instance() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  /// Loads the cached menu snapshot, or `null` when missing or corrupt.
  Future<CachedMenuSnapshot?> loadMenu() async {
    final prefs = await _instance();
    final raw = prefs.getString(storageKey);
    final decoded = MenuCacheCodec.decode(raw);
    if (raw != null && decoded == null) {
      await prefs.remove(storageKey);
    }
    return decoded;
  }

  /// Saves [items] as the latest cached menu snapshot.
  Future<void> saveMenu(List<MenuItem> items, {DateTime? savedAt}) async {
    final prefs = await _instance();
    final encoded = MenuCacheCodec.encode(items, savedAt: savedAt);
    await prefs.setString(storageKey, encoded);
  }

  /// Clears any cached menu snapshot.
  Future<void> clear() async {
    final prefs = await _instance();
    await prefs.remove(storageKey);
  }
}
