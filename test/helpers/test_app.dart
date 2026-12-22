import 'dart:convert';

import 'package:cafeteria_app/core/router/app_router.dart';
import 'package:cafeteria_app/core/theme/app_theme.dart';
import 'package:cafeteria_app/features/cart/data/datasources/cart_local_data_source.dart';
import 'package:cafeteria_app/features/cart/presentation/providers/cart_providers.dart';
import 'package:cafeteria_app/features/menu/data/datasources/menu_api_service.dart';
import 'package:cafeteria_app/features/menu/data/datasources/menu_cache_data_source.dart';
import 'package:cafeteria_app/features/menu/presentation/providers/menu_providers.dart';
import 'package:cafeteria_app/features/orders/data/datasources/order_api_service.dart';
import 'package:cafeteria_app/features/orders/presentation/providers/order_api_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String testBaseUrl = 'http://127.0.0.1:8000/api/v1';

/// Sample menu items matching Simret's FastAPI Menu API contract.
final List<Map<String, dynamic>> sampleApiMenuItems = [
  {
    'id': 'meal-chicken-sandwich',
    'name': 'Chicken Sandwich',
    'description': 'Grilled spiced chicken breast on toasted ciabatta.',
    'price': 150.0,
    'imageUrl': null,
    'category': 'Meals',
    'isAvailable': true,
    'preparationTime': 10,
  },
  {
    'id': 'meal-pasta',
    'name': 'Pasta',
    'description': 'Al dente penne tossed in tomato basil sauce.',
    'price': 180.0,
    'imageUrl': null,
    'category': 'Meals',
    'isAvailable': true,
    'preparationTime': 12,
  },
  {
    'id': 'drink-macchiato',
    'name': 'Ethiopian Macchiato',
    'description': 'Freshly pulled espresso layered with steamed milk.',
    'price': 60.0,
    'imageUrl': null,
    'category': 'Drinks',
    'isAvailable': true,
    'preparationTime': 4,
  },
  {
    'id': 'drink-mango-juice',
    'name': 'Fresh Mango Juice',
    'description': 'Chilled seasonal mango puree blended to order.',
    'price': 95.0,
    'imageUrl': null,
    'category': 'Drinks',
    'isAvailable': false,
    'preparationTime': 5,
  },
];

/// Sample HTTP 201 order payload matching Simret's target Order API contract.
Map<String, dynamic> sampleApiOrderResponse({
  String id = 'order_123',
  String pickupToken = 'A123',
  double totalAmount = 300.0,
  int estimatedWaitMinutes = 15,
  String status = 'pending',
}) => {
  'id': id,
  'userId': 'user_123',
  'customerName': 'Meresiet Zekiros',
  'phoneNumber': '0911223344',
  'pickupNote': null,
  'paymentMethod': 'counter',
  'items': [
    {
      'menuItemId': 'meal-chicken-sandwich',
      'name': 'Chicken Sandwich',
      'unitPrice': 150.0,
      'quantity': 2,
      'subtotal': totalAmount,
    },
  ],
  'totalAmount': totalAmount,
  'status': status,
  'estimatedWaitMinutes': estimatedWaitMinutes,
  'pickupToken': pickupToken,
  'createdAt': '2026-12-22T16:30:00Z',
  'updatedAt': '2026-12-22T16:30:00Z',
};

/// Creates a [MockClient] serving [sampleApiMenuItems] for `GET /menu` and
/// `GET /menu/{id}`.
MockClient createSampleMenuMockClient({
  List<Map<String, dynamic>>? items,
}) {
  final data = items ?? sampleApiMenuItems;
  return MockClient((request) async {
    if (request.url.path.endsWith('/menu')) {
      return http.Response(jsonEncode({'items': data}), 200);
    }
    if (request.url.path.contains('/menu/')) {
      final id = Uri.decodeComponent(request.url.pathSegments.last);
      for (final item in data) {
        if (item['id'] == id) {
          return http.Response(jsonEncode(item), 200);
        }
      }
      return http.Response(
        jsonEncode({'detail': 'Menu item not found'}),
        404,
      );
    }
    return http.Response(jsonEncode({'detail': 'Not found'}), 404);
  });
}

/// Builds a [CafeteriaApp]-equivalent widget wrapped in an overridable
/// [ProviderScope] so tests can inject fake HTTP clients and local storage.
Widget buildTestApp({
  MenuApiService? menuApiService,
  OrderApiService? orderApiService,
  MenuCacheDataSource? menuCacheDataSource,
  CartLocalDataSource? cartLocalDataSource,
  Future<String?> Function()? getAuthToken,
}) {
  final resolvedMenuApi =
      menuApiService ??
      MenuApiService(
        client: createSampleMenuMockClient(),
        baseUrl: testBaseUrl,
      );

  final resolvedTokenProvider = getAuthToken ?? () async => 'test-id-token';
  final resolvedOrderApi =
      orderApiService ??
      OrderApiService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode(sampleApiOrderResponse()),
            201,
          ),
        ),
        baseUrl: testBaseUrl,
        getAuthToken: resolvedTokenProvider,
      );

  return ProviderScope(
    overrides: [
      menuApiServiceProvider.overrideWithValue(resolvedMenuApi),
      orderApiServiceProvider.overrideWithValue(resolvedOrderApi),
      authTokenProvider.overrideWithValue(resolvedTokenProvider),
      if (menuCacheDataSource != null)
        menuCacheDataSourceProvider.overrideWithValue(menuCacheDataSource),
      if (cartLocalDataSource != null)
        cartLocalDataSourceProvider.overrideWithValue(cartLocalDataSource),
    ],
    child: Consumer(
      builder: (context, ref, _) => MaterialApp.router(
        title: 'Smart Cafeteria',
        theme: AppTheme.light,
        routerConfig: ref.watch(appRouterProvider),
        debugShowCheckedModeBanner: false,
      ),
    ),
  );
}
