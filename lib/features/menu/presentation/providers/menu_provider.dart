import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';
import '../../data/repositories/in_memory_menu_repository.dart';
import '../../data/repositories/firestore_menu_repository.dart';

// ── Repository provider ────────────────────────────────────────────────────

/// Provides the singleton [MenuRepository] implementation.
final menuRepositoryProvider = Provider<MenuRepository>(
  (_) => InMemoryMenuRepository(),
);

/// Optional provider for Firebase-backed menu data. Override
/// [menuRepositoryProvider] with this implementation after Firebase setup.
final firestoreMenuRepositoryProvider = Provider<MenuRepository>(
  (_) => FirestoreMenuRepository(),
);

// ── Data providers ─────────────────────────────────────────────────────────

/// Asynchronously loads and exposes the full menu.
final menuItemsProvider = StreamProvider<List<MenuItem>>((ref) {
  return ref.watch(menuRepositoryProvider).watchAll();
});

/// Provides menu items filtered to a specific [MenuCategory].
final menuByCategoryProvider =
    FutureProvider.family<List<MenuItem>, MenuCategory>((ref, category) {
  return ref.watch(menuRepositoryProvider).getByCategory(category);
});

final menuAvailabilityProvider =
    Provider.family<AsyncValue<bool>, String>((ref, itemId) {
  final items = ref.watch(menuItemsProvider);
  return items.whenData(
    (menu) => menu
        .where((item) => item.id == itemId)
        .map((item) => item.isAvailable)
        .firstOrElse(false),
  );
});

extension<T> on Iterable<T> {
  T firstOrElse(T fallback) => isEmpty ? fallback : first;
}
