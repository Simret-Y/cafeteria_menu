// TEMPORARY INTEGRATION DEPENDENCY (Member 3 — Tinsae Aysheshim):
// Menu repository and catalog providers are temporary stubs so Member 2's
// customer screens can build and test independently. Reconcile or replace with
// Tinsae's menu providers once merged.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:async';

import '../../../../core/network/api_exception.dart';
import '../../data/datasources/menu_api_service.dart';
import '../../data/datasources/menu_cache_data_source.dart';
import '../../data/repositories/firestore_menu_repository.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/repositories/menu_repository.dart';

final menuApiServiceProvider = Provider<MenuApiService>(
  (_) => MenuApiService(),
);

final menuCacheDataSourceProvider = Provider<MenuCacheDataSource>(
  (_) => MenuCacheDataSource(),
);

enum MenuCatalogSource { firestore, rest }

final menuCatalogSourceProvider = Provider<MenuCatalogSource>((ref) {
  return Firebase.apps.isEmpty
      ? MenuCatalogSource.rest
      : MenuCatalogSource.firestore;
});

class _ApiMenuRepository implements MenuRepository {
  _ApiMenuRepository(this.service);
  final MenuApiService service;

  @override
  Future<List<MenuItem>> fetchMenuItems() async =>
      (await service.fetchMenu()).map((dto) => dto.toDomain()).toList();

  @override
  Future<void> updateAvailability(String itemId, bool isAvailable) async {
    throw UnsupportedError(
      'FastAPI menu availability updates are not exposed by this client.',
    );
  }
}

final menuRepositoryProvider = Provider<MenuRepository>(
  (ref) => _ApiMenuRepository(ref.watch(menuApiServiceProvider)),
);

class MenuCatalogState {
  const MenuCatalogState(
    this.items, {
    this.isFromCache = false,
    this.error,
  });

  final List<MenuItem> items;
  final bool isFromCache;
  final Object? error;
}

/// All cafeteria menu items from the repository.
class MenuCatalogNotifier extends Notifier<List<MenuItem>> {
  @override
  List<MenuItem> build() {
    ref.listen<AsyncValue<MenuCatalogState>>(menuCatalogProvider, (_, next) {
      next.whenData((catalog) => state = catalog.items);
    });
    return const [];
  }

  void setAvailability(String itemId, bool isAvailable) {
    state = [
      for (final item in state)
        if (item.id == itemId)
          item.copyWith(isAvailable: isAvailable)
        else
          item,
    ];
  }

  void addItem(MenuItem item) {
    state = [...state, item];
  }

  void updateItem(MenuItem item) {
    state = [
      for (final existing in state)
        if (existing.id == item.id) item else existing,
    ];
  }

  void removeItem(String itemId) {
    state = state.where((item) => item.id != itemId).toList();
  }
}

final menuItemsProvider = NotifierProvider<MenuCatalogNotifier, List<MenuItem>>(
  MenuCatalogNotifier.new,
);

class MenuCatalogAsyncNotifier extends AsyncNotifier<MenuCatalogState> {
  StreamSubscription<List<MenuItem>>? _subscription;

  @override
  Future<MenuCatalogState> build() async {
    ref.onDispose(() => _subscription?.cancel());
    if (ref.watch(menuCatalogSourceProvider) == MenuCatalogSource.firestore) {
      _subscription?.cancel();
      final stream =
          ref.read(firestoreMenuRepositoryProvider).watchAllItems();
      _subscription = stream.listen(
        (items) {
          state = AsyncData(MenuCatalogState(List.unmodifiable(items)));
        },
        onError: (Object error, StackTrace stackTrace) {
          state = AsyncError(error, stackTrace);
        },
      );
      final items = await stream.first;
      final catalog =
          MenuCatalogState(List.unmodifiable(items));
      state = AsyncData(catalog);
      return catalog;
    }
    return _loadFromRest();
  }

  Future<MenuCatalogState> _loadFromRest() async {
    state = const AsyncLoading();
    try {
      final items =
          await ref.read(menuRepositoryProvider).fetchMenuItems();
      try {
        await ref
            .read(menuCacheDataSourceProvider)
            .saveMenu(items);
      } catch (_) {
        // Live menu data remains valid if cache persistence fails.
      }
      final catalog = MenuCatalogState(List.unmodifiable(items));
      state = AsyncData(catalog);
      return catalog;
    } catch (error) {
      if (error is ApiException &&
          error.type != ApiErrorType.network &&
          error.type != ApiErrorType.timeout &&
          error.type != ApiErrorType.serverError) {
        final catalog = MenuCatalogState(const [], error: error);
        state = AsyncData(catalog);
        return catalog;
      }
      try {
        final cached =
            await ref.read(menuCacheDataSourceProvider).loadMenu();
        if (cached != null) {
          final catalog = MenuCatalogState(
            List.unmodifiable(cached.items),
            isFromCache: true,
          );
          state = AsyncData(catalog);
          return catalog;
        }
      } catch (_) {}
      final catalog = MenuCatalogState(const [], error: error);
      state = AsyncData(catalog);
      return catalog;
    }
  }

  Future<void> refresh() async {
    if (ref.read(menuCatalogSourceProvider) == MenuCatalogSource.firestore) {
      ref.invalidate(firestoreMenuRepositoryProvider);
      ref.invalidateSelf();
      return;
    }
    await _loadFromRest();
  }
}

final menuCatalogProvider =
    AsyncNotifierProvider<MenuCatalogAsyncNotifier, MenuCatalogState>(
      MenuCatalogAsyncNotifier.new,
    );

final firestoreMenuRepositoryProvider = Provider<FirestoreMenuRepository>(
  (ref) => FirestoreMenuRepository(),
);

final managerMenuRepositoryProvider = Provider<MenuRepository>(
  (ref) => ref.watch(firestoreMenuRepositoryProvider),
);

final managerMenuItemsProvider = StreamProvider<List<MenuItem>>((ref) {
  if (Firebase.apps.isEmpty) return Stream<List<MenuItem>>.value(const []);
  return ref.watch(firestoreMenuRepositoryProvider).watchAllItems();
});

class MenuAvailabilityNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> updateAvailability(String itemId, bool isAvailable) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(managerMenuRepositoryProvider)
          .updateAvailability(itemId, isAvailable);
      ref
          .read(menuItemsProvider.notifier)
          .setAvailability(itemId, isAvailable);
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    }
  }
}

final menuAvailabilityUpdateProvider =
    AsyncNotifierProvider<MenuAvailabilityNotifier, void>(
      MenuAvailabilityNotifier.new,
    );

/// Available category filter labels, starting with 'All'.
final menuCategoriesProvider = Provider<List<String>>((ref) {
  final seen = <String>{};
  final categories = <String>['All'];
  for (final item in ref.watch(menuItemsProvider)) {
    if (seen.add(item.category)) categories.add(item.category);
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

/// Looks up a single [MenuItem] by its ID.
final menuItemByIdProvider = Provider.family<MenuItem?, String>((ref, itemId) {
  for (final item in ref.watch(menuItemsProvider)) {
    if (item.id == itemId) return item;
  }
  return null;
});

class MenuDetailState {
  const MenuDetailState({this.item, this.error});

  final MenuItem? item;
  final Object? error;
}

final menuItemDetailProvider =
    FutureProvider.family<MenuDetailState, String>((ref, itemId) async {
  if (ref.watch(menuCatalogSourceProvider) == MenuCatalogSource.firestore) {
    final catalog = await ref.watch(menuCatalogProvider.future);
    for (final item in catalog.items) {
      if (item.id == itemId) return MenuDetailState(item: item);
    }
    return const MenuDetailState();
  }
  try {
    final dto =
        await ref.read(menuApiServiceProvider).fetchMenuItemById(itemId);
    return MenuDetailState(item: dto.toDomain());
  } on ApiException catch (error) {
    if (error.type == ApiErrorType.notFound) return const MenuDetailState();
    return MenuDetailState(error: error);
  }
});

/// Holds the currently selected menu item ID for [MenuDetailsScreen] without
/// altering Simret's `AppRoutes.menuDetails` route definition.
class SelectedMenuItemIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String itemId) {
    if (state == itemId) return;
    state = itemId;
  }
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
