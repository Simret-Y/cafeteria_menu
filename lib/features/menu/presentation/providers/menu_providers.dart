// TEMPORARY INTEGRATION DEPENDENCY (Member 3 — Tinsae Aysheshim):
// Menu repository and catalog providers are temporary stubs so Member 2's
// customer screens can build and test independently. Reconcile or replace with
// Tinsae's menu providers once merged.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client_provider.dart';
import '../../data/repositories/api_menu_repository.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';

/// Provides the active [MenuRepository] implementation.
final menuRepositoryProvider = Provider<MenuRepository>(
  (ref) => ApiMenuRepository(ref.watch(apiClientProvider)),
);

/// All cafeteria menu items from the repository.
final menuItemsProvider = FutureProvider<List<MenuItem>>(
  (ref) => ref.watch(menuRepositoryProvider).fetchMenuItems(),
);

/// Available category filter labels, starting with 'All'.
final menuCategoriesProvider = Provider<AsyncValue<List<String>>>((ref) {
  return ref.watch(menuItemsProvider).whenData((items) {
    final seen = <String>{};
    final categories = <String>['All'];
    for (final item in items) {
      if (seen.add(item.category)) categories.add(item.category);
    }
    return List.unmodifiable(categories);
  });
});

/// Menu items filtered by the active category and search query.
final filteredMenuItemsProvider = Provider<AsyncValue<List<MenuItem>>>((ref) {
  final selectedCategory = ref.watch(selectedMenuCategoryProvider);
  final query = ref.watch(menuSearchQueryProvider).trim().toLowerCase();

  return ref.watch(menuItemsProvider).whenData((items) {
    return items.where((item) {
      final matchesCategory =
          selectedCategory == 'All' || item.category == selectedCategory;
      if (!matchesCategory) return false;
      if (query.isEmpty) return true;
      return item.name.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);
    }).toList();
  });
});

/// Active category filter selected on the Customer Home screen.
class SelectedMenuCategoryNotifier extends Notifier<String> {
  @override
  String build() => 'All';

  void select(String category) => state = category;
}

final selectedMenuCategoryProvider =
    NotifierProvider<SelectedMenuCategoryNotifier, String>(
      SelectedMenuCategoryNotifier.new,
    );

/// Active search query entered on the Customer Home screen.
class MenuSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String query) => state = query;

  void clear() => state = '';
}

final menuSearchQueryProvider =
    NotifierProvider<MenuSearchQueryNotifier, String>(
      MenuSearchQueryNotifier.new,
    );

/// Looks up a single [MenuItem] by its ID.
final menuItemByIdProvider = Provider.family<AsyncValue<MenuItem?>, String?>((
  ref,
  itemId,
) {
  return ref.watch(menuItemsProvider).whenData((items) {
    final effectiveId = itemId ?? (items.isEmpty ? null : items.first.id);
    for (final item in items) {
      if (item.id == effectiveId) return item;
    }
    return null;
  });
});

/// Holds the currently selected menu item ID for [MenuDetailsScreen] without
/// altering Simret's `AppRoutes.menuDetails` route definition.
class SelectedMenuItemIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String itemId) => state = itemId;
}

final selectedMenuItemIdProvider =
    NotifierProvider<SelectedMenuItemIdNotifier, String?>(
      SelectedMenuItemIdNotifier.new,
    );

/// Tracks selected quantity per menu item on the Menu Details screen.
class MenuDetailQuantityNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  int quantityFor(String itemId) => state[itemId] ?? 1;

  void increment(String itemId) {
    final current = quantityFor(itemId);
    state = {...state, itemId: current + 1};
  }

  void decrement(String itemId) {
    final current = quantityFor(itemId);
    if (current <= 1) return;
    state = {...state, itemId: current - 1};
  }

  void reset(String itemId) {
    if (!state.containsKey(itemId)) return;
    final updated = {...state}..remove(itemId);
    state = updated;
  }
}

final menuDetailQuantityProvider =
    NotifierProvider<MenuDetailQuantityNotifier, Map<String, int>>(
      MenuDetailQuantityNotifier.new,
    );
