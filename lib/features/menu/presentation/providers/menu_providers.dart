import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/datasources/menu_api_service.dart';
import '../../data/datasources/menu_cache_codec.dart';
import '../../data/datasources/menu_cache_data_source.dart';
import '../../data/repositories/firestore_menu_repository.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';

/// Lightweight catalog payload tracking whether items came from local cache.
class MenuCatalogData {
  const MenuCatalogData({
    required this.items,
    this.isFromCache = false,
    this.cachedAt,
  });

  final List<MenuItem> items;
  final bool isFromCache;
  final DateTime? cachedAt;
}

/// Provides the FastAPI [MenuApiService] (overridable in tests).
final menuApiServiceProvider = Provider<MenuApiService>((ref) {
  final service = MenuApiService();
  ref.onDispose(service.close);
  return service;
});

/// Provides the `shared_preferences`-backed [MenuCacheDataSource].
final menuCacheDataSourceProvider = Provider<MenuCacheDataSource>(
  (ref) => MenuCacheDataSource(),
);

/// Temporary compatibility stub kept so any caller referencing
/// [menuRepositoryProvider] keeps compiling until Tinsae's canonical async
/// `MenuRepository` is merged.
final menuRepositoryProvider = Provider<MenuRepository>(
  (ref) => throw UnimplementedError(
    'menuRepositoryProvider awaits Tinsae\'s canonical async MenuRepository. '
    'Use menuCatalogProvider / menuApiServiceProvider for live FastAPI data.',
  ),
);

/// Fetches the cafeteria menu from FastAPI (`GET /menu`), caches successful
/// responses locally, and falls back to the cached snapshot when offline.
class MenuCatalogNotifier extends AsyncNotifier<MenuCatalogData> {
  @override
  Future<MenuCatalogData> build() => _fetchWithFallback();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchWithFallback);
  }

  Future<MenuCatalogData> _fetchWithFallback() async {
    final api = ref.read(menuApiServiceProvider);
    final cache = ref.read(menuCacheDataSourceProvider);

    try {
      final dtos = await api.fetchMenu();
      final items = List<MenuItem>.unmodifiable(
        dtos.map((dto) => dto.toDomain()),
      );
      try {
        await cache.saveMenu(items);
      } catch (_) {
        // Caching failures must not block displaying live API data.
      }
      return MenuCatalogData(items: items);
    } on ApiException catch (e) {
      final shouldUseCache =
          e.type == ApiErrorType.network ||
          e.type == ApiErrorType.timeout ||
          e.type == ApiErrorType.serverError;
      if (!shouldUseCache) {
        rethrow;
      }

      final cached = await _safeLoadCache(cache);
      if (cached != null && cached.items.isNotEmpty) {
        return MenuCatalogData(
          items: cached.items,
          isFromCache: true,
          cachedAt: cached.savedAt,
        );
      }
      rethrow;
    }
  }

  Future<CachedMenuSnapshot?> _safeLoadCache(MenuCacheDataSource cache) async {
    try {
      return await cache.loadMenu();
    } catch (_) {
      return null;
    }
  }
}

final menuCatalogProvider =
    AsyncNotifierProvider<MenuCatalogNotifier, MenuCatalogData>(
      MenuCatalogNotifier.new,
      retry: (retryCount, error) => null,
    );

/// All cafeteria menu items from the active catalog snapshot (empty while
/// loading or errored). Prefer watching [menuCatalogProvider] for UI states.
final menuItemsProvider = Provider<List<MenuItem>>(
  (ref) => ref.watch(menuCatalogProvider).value?.items ?? const [],
);

/// Available category filter labels, starting with 'All'.
final menuCategoriesProvider = Provider<List<String>>((ref) {
  final items = ref.watch(menuItemsProvider);
  final seen = <String>{};
  final categories = <String>['All'];
  for (final item in items) {
    if (seen.add(item.category)) {
      categories.add(item.category);
    }
  }
  return List.unmodifiable(categories);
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

/// Menu items filtered by the active category and search query.
final filteredMenuItemsProvider = Provider<List<MenuItem>>((ref) {
  final items = ref.watch(menuItemsProvider);
  final selectedCategory = ref.watch(selectedMenuCategoryProvider);
  final query = ref.watch(menuSearchQueryProvider).trim().toLowerCase();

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

/// Fetches a single [MenuItem] from `GET /menu/{id}`, falling back to the
/// loaded/cached catalog item when offline.
final menuItemDetailProvider =
    FutureProvider.family<MenuItem?, String>((ref, itemId) async {
      final api = ref.read(menuApiServiceProvider);
      try {
        final dto = await api.fetchMenuItemById(itemId);
        return dto.toDomain();
      } on ApiException catch (e) {
        if (e.type == ApiErrorType.notFound) {
          return null;
        }
        final existing = _findInList(ref.read(menuItemsProvider), itemId);
        if (existing != null) return existing;

        try {
          final cached = await ref.read(menuCacheDataSourceProvider).loadMenu();
          final fromCache = cached == null
              ? null
              : _findInList(cached.items, itemId);
          if (fromCache != null) return fromCache;
        } catch (_) {
          // Ignore cache errors and surface the original API failure.
        }
        rethrow;
      }
    }, retry: (retryCount, error) => null);

/// Synchronous lookup against the currently loaded catalog snapshot.
final menuItemByIdProvider = Provider.family<MenuItem?, String>(
  (ref, itemId) => _findInList(ref.watch(menuItemsProvider), itemId),
);

MenuItem? _findInList(List<MenuItem> items, String itemId) {
  for (final item in items) {
    if (item.id == itemId) return item;
  }
  return null;
}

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

final firestoreMenuRepositoryProvider = Provider<FirestoreMenuRepository>(
  (_) => FirestoreMenuRepository(),
);

final firestoreMenuItemsProvider = StreamProvider<List<MenuItem>>((ref) {
  if (Firebase.apps.isEmpty) {
    return const Stream<List<MenuItem>>.empty();
  }
  return ref.watch(firestoreMenuRepositoryProvider).watchAllItems();
});
