import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';
import '../../data/repositories/in_memory_menu_repository.dart';

// ── Repository provider ────────────────────────────────────────────────────

/// Provides the singleton [MenuRepository] implementation.
final menuRepositoryProvider = Provider<MenuRepository>(
  (_) => InMemoryMenuRepository(),
);

// ── Data providers ─────────────────────────────────────────────────────────

/// Asynchronously loads and exposes the full menu.
final menuItemsProvider = FutureProvider<List<MenuItem>>((ref) {
  return ref.watch(menuRepositoryProvider).getAll();
});

/// Provides menu items filtered to a specific [MenuCategory].
final menuByCategoryProvider =
    FutureProvider.family<List<MenuItem>, MenuCategory>((ref, category) {
  return ref.watch(menuRepositoryProvider).getByCategory(category);
});
