import '../../domain/models/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';
import '../sample_menu_data.dart';

/// In-memory implementation of [MenuRepository].
///
/// All data lives in [sampleMenuItems]. This implementation is intentionally
/// simple; a real network or database implementation will be substituted in
/// Milestone 2.
class InMemoryMenuRepository implements MenuRepository {
  // Keep a mutable copy so other layers (e.g. manager CRUD in later milestones)
  // can operate on the same instance without external side-effects.
  final List<MenuItem> _items = List.from(sampleMenuItems);

  @override
  Future<List<MenuItem>> getAll() async => List.unmodifiable(_items);

  @override
  Future<MenuItem?> getById(String id) async {
    try {
      return _items.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<MenuItem>> getByCategory(MenuCategory category) async =>
      _items.where((item) => item.category == category).toList();
}
