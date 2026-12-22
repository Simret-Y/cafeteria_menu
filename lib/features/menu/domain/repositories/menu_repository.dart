import '../models/menu_item.dart';

/// Abstract repository interface for the menu feature.
///
/// Implementations must remain pure Dart (no Flutter dependency) so that they
/// can be tested without a widget environment.
abstract class MenuRepository {
  /// Returns every available [MenuItem] in the cafeteria.
  Future<List<MenuItem>> getAll();

  /// Returns a single [MenuItem] by its [id], or `null` when not found.
  Future<MenuItem?> getById(String id);

  /// Returns all items that belong to the given [category].
  Future<List<MenuItem>> getByCategory(MenuCategory category);

  /// Updates the availability of a menu item by its [id].
  Future<void> updateAvailability(String id, bool isAvailable);

  /// Emits menu changes in real time when the repository supports it.
  Stream<List<MenuItem>> watchAll();
}
