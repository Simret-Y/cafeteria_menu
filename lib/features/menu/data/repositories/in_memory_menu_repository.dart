import 'dart:async';

import '../../domain/models/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';
import '../sample_menu_data.dart';

/// In-memory implementation of [MenuRepository].
///
/// All data lives in `sampleMenuItems`. This implementation is intentionally
/// simple; a real network or database implementation will be substituted in
/// Milestone 2.
class InMemoryMenuRepository implements MenuRepository {
  final List<MenuItem> _items = List.from(sampleMenuItems);
  final StreamController<List<MenuItem>> _controller =
      StreamController<List<MenuItem>>.broadcast();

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

  @override
  Future<void> updateAvailability(String id, bool isAvailable) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) throw ArgumentError('Menu item $id not found');
    _items[index] = _items[index].copyWith(isAvailable: isAvailable);
    _controller.add(List.unmodifiable(_items));
  }

  @override
  Stream<List<MenuItem>> watchAll() async* {
    yield List.unmodifiable(_items);
    yield* _controller.stream;
  }
}
