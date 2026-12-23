import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/cart_item.dart';
import 'cart_storage_codec.dart';

/// Local persistence data source for customer cart items using
/// `shared_preferences`.
///
/// Designed to plug into Tinsae's canonical async `CartRepository` without
/// duplicating the repository interface. Supports either an injected
/// [SharedPreferences] instance (for tests / `ProviderScope` overrides) or lazy
/// initialization via `SharedPreferences.getInstance()`.
class CartLocalDataSource {
  CartLocalDataSource({
    this._preferences,
    this.storageKey = CartStorageCodec.storageKey,
  });

  SharedPreferences? _preferences;
  final String storageKey;

  Future<SharedPreferences> _instance() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  /// Loads persisted cart items.
  ///
  /// If stored data is corrupt or uses an unsupported schema version, clears
  /// the invalid entry and returns an empty list so startup never crashes.
  Future<List<CartItem>> loadCart() async {
    final prefs = await _instance();
    final raw = prefs.getString(storageKey);
    final decoded = CartStorageCodec.decode(raw);
    if (decoded == null) {
      await prefs.remove(storageKey);
      return const [];
    }
    return decoded;
  }

  /// Persists [items] as a versioned JSON snapshot.
  ///
  /// Removes the key when [items] is empty to keep local storage clean.
  Future<void> saveCart(List<CartItem> items) async {
    final prefs = await _instance();
    if (items.isEmpty) {
      await prefs.remove(storageKey);
      return;
    }
    final encoded = CartStorageCodec.encode(items);
    await prefs.setString(storageKey, encoded);
  }

  /// Deletes all locally persisted cart items.
  Future<void> clearCart() async {
    final prefs = await _instance();
    await prefs.remove(storageKey);
  }
}
