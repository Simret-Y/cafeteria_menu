import 'dart:async';
import 'dart:convert';

import 'package:cafeteria_app/core/router/app_router.dart';
import 'package:cafeteria_app/core/theme/app_theme.dart';
import 'package:cafeteria_app/features/auth/presentation/providers/auth_form_providers.dart';
import 'package:cafeteria_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:cafeteria_app/features/cart/data/datasources/cart_local_data_source.dart';
import 'package:cafeteria_app/features/cart/presentation/providers/cart_providers.dart'
    hide orderRepositoryProvider;
import 'package:cafeteria_app/features/menu/data/datasources/menu_api_service.dart';
import 'package:cafeteria_app/features/menu/data/datasources/menu_cache_data_source.dart';
import 'package:cafeteria_app/features/menu/presentation/providers/menu_providers.dart';
import 'package:cafeteria_app/features/orders/data/datasources/order_api_service.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order_status.dart';
import 'package:cafeteria_app/features/orders/domain/repositories/order_repository.dart';
import 'package:cafeteria_app/features/orders/presentation/providers/order_api_providers.dart';
import 'package:cafeteria_app/features/orders/presentation/providers/order_providers.dart';
import 'package:cafeteria_app/features/staff/presentation/providers/staff_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAuthNotifier extends AuthNotifier {
  _TestAuthNotifier({this.defaultRole = UserRole.customer});

  final UserRole defaultRole;

  @override
  Future<UserRole> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    ref.read(customerDisplayNameProvider.notifier).setFromEmail(email);
    state = AuthState(
      role: defaultRole,
      userId: 'integration-uid',
      email: email.trim(),
      displayName: ref.read(customerDisplayNameProvider),
    );
    return defaultRole;
  }

  @override
  Future<UserRole> registerWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmed = name.trim();
    ref.read(customerDisplayNameProvider.notifier).setName(trimmed);
    state = AuthState(
      role: UserRole.customer,
      userId: 'integration-uid',
      email: email.trim(),
      displayName: trimmed,
    );
    return UserRole.customer;
  }

  @override
  Future<void> signOutFirebase() async {
    ref.read(customerDisplayNameProvider.notifier).clear();
    state = const AuthState();
  }
}

class _InMemoryLiveOrderRepo implements OrderRepository {
  _InMemoryLiveOrderRepo([List<Order> initial = const []])
    : _orders = List<Order>.from(initial);

  final List<Order> _orders;
  final StreamController<List<Order>> _controller =
      StreamController<List<Order>>.broadcast();

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(List<Order>.unmodifiable(_orders));
    }
  }

  @override
  Stream<List<Order>> watchAllOrders() {
    return Stream<List<Order>>.multi((controller) {
      controller.add(List<Order>.unmodifiable(_orders));
      final sub = _controller.stream.listen(
        controller.add,
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Stream<Order?> watchOrder(String id) {
    return watchAllOrders().map((orders) {
      for (final order in orders) {
        if (order.id == id) return order;
      }
      return null;
    });
  }

  @override
  Future<Order> createOrder(Order order) async {
    _orders.insert(0, order);
    _emit();
    return order;
  }

  @override
  Future<Order> updateStatus(String id, OrderStatus status) async {
    final index = _orders.indexWhere((o) => o.id == id);
    if (index < 0) {
      throw ArgumentError('Order "$id" not found');
    }
    final current = _orders[index];
    if (current.status != status && !current.status.canTransitionTo(status)) {
      throw StateError(
        'Invalid transition: ${current.status.name} -> ${status.name}',
      );
    }
    final updated = current.copyWith(status: status);
    _orders[index] = updated;
    _emit();
    return updated;
  }

  Future<void> dispose() => _controller.close();
}

const _sampleMenuJson = [
  {
    'id': 'meal-1',
    'name': 'Chicken Sandwich',
    'description': 'Grilled spiced chicken breast.',
    'price': 150.0,
    'imageUrl': null,
    'category': 'Meals',
    'isAvailable': true,
    'preparationTime': 10,
  },
  {
    'id': 'drink-1',
    'name': 'Ethiopian Macchiato',
    'description': 'Espresso layered with steamed milk.',
    'price': 60.0,
    'imageUrl': null,
    'category': 'Drinks',
    'isAvailable': true,
    'preparationTime': 4,
  },
];

Map<String, dynamic> _orderPayload({String status = 'pending'}) => {
  'id': 'order-int-1',
  'userId': 'integration-uid',
  'customerName': 'Tinsae Aysheshim',
  'phoneNumber': '0911223344',
  'pickupNote': null,
  'paymentMethod': 'counter',
  'items': [
    {
      'menuItemId': 'meal-1',
      'name': 'Chicken Sandwich',
      'unitPrice': 150.0,
      'quantity': 1,
      'subtotal': 150.0,
    },
  ],
  'totalAmount': 150.0,
  'status': status,
  'estimatedWaitMinutes': 10,
  'pickupToken': 'PK-42',
  'createdAt': '2026-12-30T10:00:00Z',
  'updatedAt': '2026-12-30T10:00:00Z',
};

Widget _buildIntegrationApp({
  required UserRole role,
  required OrderRepository orderRepo,
  required MockClient orderClient,
}) {
  final menuApi = MenuApiService(
    baseUrl: 'http://127.0.0.1:8000/api/v1',
    client: MockClient((request) async {
      if (request.url.path.endsWith('/menu')) {
        return http.Response(jsonEncode({'items': _sampleMenuJson}), 200);
      }
      return http.Response(jsonEncode(_sampleMenuJson.first), 200);
    }),
  );
  final orderApi = OrderApiService(
    baseUrl: 'http://127.0.0.1:8000/api/v1',
    client: orderClient,
    getAuthToken: () async => 'integration-token',
  );

  return ProviderScope(
    overrides: [
      authProvider.overrideWith(() => _TestAuthNotifier(defaultRole: role)),
      menuApiServiceProvider.overrideWithValue(menuApi),
      menuCatalogSourceProvider.overrideWithValue(MenuCatalogSource.rest),
      menuCacheDataSourceProvider.overrideWithValue(MenuCacheDataSource()),
      cartLocalDataSourceProvider.overrideWithValue(CartLocalDataSource()),
      orderApiServiceProvider.overrideWithValue(orderApi),
      orderRepositoryProvider.overrideWithValue(orderRepo),
      staffOrderRepositoryProvider.overrideWithValue(orderRepo),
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'customer end-to-end flow: login, browse menu, add to cart, checkout, track order',
    (tester) async {
      final orderRepo = _InMemoryLiveOrderRepo();
      addTearDown(orderRepo.dispose);

      await tester.pumpWidget(
        _buildIntegrationApp(
          role: UserRole.customer,
          orderRepo: orderRepo,
          orderClient: MockClient(
            (_) async => http.Response(jsonEncode(_orderPayload()), 201),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Story 1: Login screen -> sign in
      expect(find.byKey(const ValueKey('login_email_field')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('login_email_field')),
        'tinsae@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'password123',
      );
      await tester.tap(find.byKey(const ValueKey('login_submit_button')));
      await tester.pumpAndSettle();

      // Story 2: Menu loads and search filters items
      expect(find.text('Chicken Sandwich'), findsOneWidget);
      expect(find.text('Ethiopian Macchiato'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('menu_search_field')),
        'Chicken',
      );
      await tester.pumpAndSettle();
      expect(find.text('Chicken Sandwich'), findsOneWidget);
      expect(find.text('Ethiopian Macchiato'), findsNothing);

      // Story 3: Add item to cart and submit checkout
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cart'));
      await tester.pumpAndSettle();
      expect(find.text('Chicken Sandwich'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('checkout_name_field')),
        'Tinsae Aysheshim',
      );
      await tester.enterText(
        find.byKey(const ValueKey('checkout_phone_field')),
        '0911223344',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('place_order_button')),
      );
      await tester.tap(find.byKey(const ValueKey('place_order_button')));
      await tester.pumpAndSettle();

      // Story 4: Order confirmation -> Order Tracking
      expect(find.text('Order Placed'), findsOneWidget);
      await tester.tap(find.text('Track Order'));
      await tester.pumpAndSettle();
      expect(find.textContaining('PK-42'), findsOneWidget);
    },
  );

  testWidgets(
    'checkout failure preserves cart items and displays error banner',
    (tester) async {
      final orderRepo = _InMemoryLiveOrderRepo();
      addTearDown(orderRepo.dispose);

      await tester.pumpWidget(
        _buildIntegrationApp(
          role: UserRole.customer,
          orderRepo: orderRepo,
          orderClient: MockClient(
            (_) async =>
                http.Response(jsonEncode({'detail': 'Server error'}), 500),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_email_field')),
        'tinsae@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'password123',
      );
      await tester.tap(find.byKey(const ValueKey('login_submit_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cart'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('checkout_name_field')),
        'Tinsae Aysheshim',
      );
      await tester.enterText(
        find.byKey(const ValueKey('checkout_phone_field')),
        '0911223344',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('place_order_button')),
      );
      await tester.tap(find.byKey(const ValueKey('place_order_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('checkout_error_banner')), findsOneWidget);
      expect(find.text('Chicken Sandwich x1'), findsOneWidget);
    },
  );

  testWidgets(
    'staff workflow: sees incoming order and marks it accepted',
    (tester) async {
      final initialOrder = Order(
        id: 'order-staff-1',
        customerName: 'Abebe Bekele',
        items: const [],
        totalPrice: 150,
        estimatedWaitMinutes: 10,
        createdAt: DateTime.utc(2026, 12, 30, 10),
        status: OrderStatus.pending,
        phoneNumber: '0911000000',
      );
      final orderRepo = _InMemoryLiveOrderRepo([initialOrder]);
      addTearDown(orderRepo.dispose);

      await tester.pumpWidget(
        _buildIntegrationApp(
          role: UserRole.staff,
          orderRepo: orderRepo,
          orderClient: MockClient(
            (_) async => http.Response(jsonEncode(_orderPayload()), 201),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_email_field')),
        'staff@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'password123',
      );
      await tester.tap(find.byKey(const ValueKey('login_submit_button')));
      await tester.pumpAndSettle();

      // Story 5: Staff sees order and advances status
      expect(find.text('order-staff-1'), findsOneWidget);
      expect(find.text('Mark Accepted'), findsOneWidget);
      await tester.tap(find.text('Mark Accepted'));
      await tester.pumpAndSettle();

      expect(find.text('Accepted'), findsOneWidget);
    },
  );
}
