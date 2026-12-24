import 'dart:async';
import 'dart:convert';

import 'package:cafeteria_app/features/menu/data/datasources/menu_api_service.dart';
import 'package:cafeteria_app/features/menu/data/datasources/menu_cache_codec.dart';
import 'package:cafeteria_app/features/menu/data/datasources/menu_cache_data_source.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:cafeteria_app/features/menu/presentation/providers/menu_providers.dart';
import 'package:cafeteria_app/features/menu/presentation/screens/menu_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app.dart';

class _FailingMenuCacheDataSource extends MenuCacheDataSource {
  _FailingMenuCacheDataSource({
    this.failLoad = false,
    this.failSave = false,
    super.preferences,
  });

  final bool failLoad;
  final bool failSave;

  @override
  Future<CachedMenuSnapshot?> loadMenu() async {
    if (failLoad) throw Exception('Simulated menu cache read failure');
    return super.loadMenu();
  }

  @override
  Future<void> saveMenu(List<MenuItem> items, {DateTime? savedAt}) async {
    if (failSave) throw Exception('Simulated menu cache write failure');
    return super.saveMenu(items, savedAt: savedAt);
  }
}

Future<void> _goHome(WidgetTester tester) async {
  await tester.tap(find.text('Continue as Customer'));
  await tester.pump();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Real menu integration (Task 1)', () {
    testWidgets('shows loading state then renders API items', (
      WidgetTester tester,
    ) async {
      final completer = Completer<http.Response>();
      final menuApi = MenuApiService(
        baseUrl: testBaseUrl,
        client: MockClient((_) => completer.future),
      );

      await tester.pumpWidget(buildTestApp(menuApiService: menuApi));
      await tester.pumpAndSettle();
      await _goHome(tester);
      await tester.pump();

      expect(find.text("Loading today's menu..."), findsOneWidget);

      completer.complete(
        http.Response(jsonEncode({'items': sampleApiMenuItems}), 200),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chicken Sandwich'), findsOneWidget);
      expect(find.text('Pasta'), findsOneWidget);
    });

    testWidgets('shows error state with retry and recovers on retry', (
      WidgetTester tester,
    ) async {
      var calls = 0;
      final menuApi = MenuApiService(
        baseUrl: testBaseUrl,
        client: MockClient((_) async {
          calls++;
          if (calls == 1) {
            return http.Response(
              jsonEncode({'detail': 'Menu service unavailable'}),
              500,
            );
          }
          return http.Response(
            jsonEncode({'items': sampleApiMenuItems}),
            200,
          );
        }),
      );

      await tester.pumpWidget(buildTestApp(menuApiService: menuApi));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue as Customer'));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load menu"), findsOneWidget);
      expect(find.text('Menu service unavailable'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Chicken Sandwich'), findsOneWidget);
    });

    testWidgets('shows empty state when API returns empty items list', (
      WidgetTester tester,
    ) async {
      final menuApi = MenuApiService(
        baseUrl: testBaseUrl,
        client: MockClient(
          (_) async => http.Response(jsonEncode({'items': []}), 200),
        ),
      );

      await tester.pumpWidget(buildTestApp(menuApiService: menuApi));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue as Customer'));
      await tester.pumpAndSettle();

      expect(find.text('No menu items available'), findsOneWidget);
    });

    testWidgets('falls back to cached menu when API fails offline', (
      WidgetTester tester,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      final cache = MenuCacheDataSource(preferences: prefs);
      await cache.saveMenu(const [
        MenuItem(
          id: 'cached-1',
          name: 'Cached Chechebsa',
          description: 'Served from local cache',
          price: 140,
          imageUrl: '',
          category: 'Breakfast',
          isAvailable: true,
          prepTimeMinutes: 8,
        ),
      ]);

      final menuApi = MenuApiService(
        baseUrl: testBaseUrl,
        client: MockClient(
          (_) async => throw http.ClientException('Offline'),
        ),
      );

      await tester.pumpWidget(
        buildTestApp(menuApiService: menuApi, menuCacheDataSource: cache),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue as Customer'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('menu_offline_cache_banner')),
        findsOneWidget,
      );
      expect(find.text('Cached Chechebsa'), findsOneWidget);
    });

    testWidgets('supports pull-to-refresh on CustomerHomeScreen', (
      WidgetTester tester,
    ) async {
      var calls = 0;
      final menuApi = MenuApiService(
        baseUrl: testBaseUrl,
        client: MockClient((_) async {
          calls++;
          return http.Response(
            jsonEncode({'items': sampleApiMenuItems}),
            200,
          );
        }),
      );

      await tester.pumpWidget(buildTestApp(menuApiService: menuApi));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue as Customer'));
      await tester.pumpAndSettle();
      expect(calls, 1);

      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(calls, greaterThanOrEqualTo(2));
    });

    testWidgets('MenuDetailsScreen handles 404 not-found response cleanly', (
      WidgetTester tester,
    ) async {
      final menuApi = MenuApiService(
        baseUrl: testBaseUrl,
        client: MockClient((request) async {
          if (request.url.path.endsWith('/menu')) {
            return http.Response(
              jsonEncode({'items': sampleApiMenuItems}),
              200,
            );
          }
          return http.Response(
            jsonEncode({'detail': 'Menu item not found'}),
            404,
          );
        }),
      );

      await tester.pumpWidget(buildTestApp(menuApiService: menuApi));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue as Customer'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('View Details').first);
      await tester.pumpAndSettle();

      expect(find.text('Menu item not found'), findsOneWidget);
      expect(find.text('Back to Menu'), findsOneWidget);
    });

    testWidgets(
      'MenuDetailsScreen pull-to-refresh failure shows error/retry without throwing',
      (WidgetTester tester) async {
        var detailCalls = 0;
        final menuApi = MenuApiService(
          baseUrl: testBaseUrl,
          client: MockClient((request) async {
            if (request.url.path.endsWith('/menu')) {
              return http.Response(jsonEncode({'items': []}), 200);
            }
            detailCalls++;
            if (detailCalls == 1) {
              return http.Response(
                jsonEncode(sampleApiMenuItems.first),
                200,
              );
            }
            return http.Response(
              jsonEncode({'detail': 'Detail server error'}),
              500,
            );
          }),
        );

        var selectionScheduled = false;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              menuApiServiceProvider.overrideWithValue(menuApi),
              menuCatalogSourceProvider.overrideWithValue(MenuCatalogSource.rest),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                if (!selectionScheduled) {
                  selectionScheduled = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                  ref
                      .read(selectedMenuItemIdProvider.notifier)
                      .select('meal-chicken-sandwich');
                  });
                }
                return const MaterialApp(home: MenuDetailsScreen());
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Chicken Sandwich'), findsOneWidget);

        await tester.fling(
          find.byType(ListView).first,
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(detailCalls, 2);
        expect(find.text("Couldn't load meal details"), findsOneWidget);
        expect(find.text('Detail server error'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      },
    );

    testWidgets(
      'does not fall back to cache on parse error',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final cache = MenuCacheDataSource(preferences: prefs);
        await cache.saveMenu(const [
          MenuItem(
            id: 'cached-1',
            name: 'Stale Cached Item',
            description: 'Should not mask contract errors',
            price: 140,
            imageUrl: '',
            category: 'Breakfast',
            isAvailable: true,
            prepTimeMinutes: 8,
          ),
        ]);

        final parseErrorApi = MenuApiService(
          baseUrl: testBaseUrl,
          client: MockClient(
            (_) async => http.Response(jsonEncode(sampleApiMenuItems), 200),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            menuApiService: parseErrorApi,
            menuCacheDataSource: cache,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue as Customer'));
        await tester.pumpAndSettle();

        expect(find.text("Couldn't load menu"), findsOneWidget);
        expect(find.text('Stale Cached Item'), findsNothing);
        expect(
          find.byKey(const ValueKey('menu_offline_cache_banner')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'does not fall back to cache on HTTP 4xx',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final cache = MenuCacheDataSource(preferences: prefs);
        await cache.saveMenu(const [
          MenuItem(
            id: 'cached-1',
            name: 'Stale Cached Item',
            description: 'Should not mask 4xx errors',
            price: 140,
            imageUrl: '',
            category: 'Breakfast',
            isAvailable: true,
            prepTimeMinutes: 8,
          ),
        ]);

        final notFoundApi = MenuApiService(
          baseUrl: testBaseUrl,
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'detail': 'Menu endpoint missing'}),
              404,
            ),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            menuApiService: notFoundApi,
            menuCacheDataSource: cache,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue as Customer'));
        await tester.pumpAndSettle();

        expect(find.text("Couldn't load menu"), findsOneWidget);
        expect(find.text('Menu endpoint missing'), findsOneWidget);
        expect(find.text('Stale Cached Item'), findsNothing);
      },
    );

    testWidgets(
      'falls back to cache on server error (500)',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final cache = MenuCacheDataSource(preferences: prefs);
        await cache.saveMenu(const [
          MenuItem(
            id: 'cached-1',
            name: 'Cached Chechebsa',
            description: 'Offline fallback item',
            price: 140,
            imageUrl: '',
            category: 'Breakfast',
            isAvailable: true,
            prepTimeMinutes: 8,
          ),
        ]);

        final serverErrorApi = MenuApiService(
          baseUrl: testBaseUrl,
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'detail': 'Internal error'}),
              500,
            ),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            menuApiService: serverErrorApi,
            menuCacheDataSource: cache,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue as Customer'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('menu_offline_cache_banner')),
          findsOneWidget,
        );
        expect(find.text('Cached Chechebsa'), findsOneWidget);
      },
    );

    testWidgets(
      'falls back to cache on timeout',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final cache = MenuCacheDataSource(preferences: prefs);
        await cache.saveMenu(const [
          MenuItem(
            id: 'cached-1',
            name: 'Cached Chechebsa',
            description: 'Offline fallback item',
            price: 140,
            imageUrl: '',
            category: 'Breakfast',
            isAvailable: true,
            prepTimeMinutes: 8,
          ),
        ]);

        final timeoutApi = MenuApiService(
          baseUrl: testBaseUrl,
          timeout: const Duration(milliseconds: 10),
          client: MockClient((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            return http.Response('{}', 200);
          }),
        );

        await tester.pumpWidget(
          buildTestApp(
            menuApiService: timeoutApi,
            menuCacheDataSource: cache,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue as Customer'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('menu_offline_cache_banner')),
          findsOneWidget,
        );
        expect(find.text('Cached Chechebsa'), findsOneWidget);
      },
    );

    testWidgets(
      'still renders live API items when menu cache save fails',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final failingCache = _FailingMenuCacheDataSource(
          preferences: prefs,
          failSave: true,
        );
        final menuApi = MenuApiService(
          baseUrl: testBaseUrl,
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'items': sampleApiMenuItems}),
              200,
            ),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            menuApiService: menuApi,
            menuCacheDataSource: failingCache,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue as Customer'));
        await tester.pumpAndSettle();

        expect(find.text('Chicken Sandwich'), findsOneWidget);
        expect(find.text('Pasta'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('menu_offline_cache_banner')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'shows API error cleanly when offline and menu cache read fails',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final failingCache = _FailingMenuCacheDataSource(
          preferences: prefs,
          failLoad: true,
        );
        final offlineApi = MenuApiService(
          baseUrl: testBaseUrl,
          client: MockClient(
            (_) async => throw http.ClientException('Offline'),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            menuApiService: offlineApi,
            menuCacheDataSource: failingCache,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue as Customer'));
        await tester.pumpAndSettle();

        expect(find.text("Couldn't load menu"), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('menu_offline_cache_banner')),
          findsNothing,
        );
      },
    );
  });
}
