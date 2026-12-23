import 'dart:async';
import 'dart:convert';

import 'package:cafeteria_app/features/cart/data/datasources/cart_local_data_source.dart';
import 'package:cafeteria_app/features/orders/data/datasources/order_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app.dart';

Future<void> _goToCheckoutWithOneItem(WidgetTester tester) async {
  await tester.tap(find.text('Continue as Customer'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Add').first);
  await tester.pumpAndSettle();

  await tester.tap(find.byTooltip('Open Cart'));
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
  await tester.pumpAndSettle();

  await tester.enterText(
    find.byKey(const ValueKey('checkout_name_field')),
    'Meresiet Zekiros',
  );
  await tester.enterText(
    find.byKey(const ValueKey('checkout_phone_field')),
    '0911223344',
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Checkout integration (Task 3)', () {
    testWidgets('submits order with Bearer token, shows server info, clears cart', (
      WidgetTester tester,
    ) async {
      late http.Request captured;
      final prefs = await SharedPreferences.getInstance();
      final cartStorage = CartLocalDataSource(preferences: prefs);
      final orderApi = OrderApiService(
        baseUrl: testBaseUrl,
        getAuthToken: () async => 'firebase-token-abc',
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode(
              sampleApiOrderResponse(
                id: 'order_900',
                pickupToken: 'B42',
                totalAmount: 150.0,
                estimatedWaitMinutes: 12,
                status: 'pending',
              ),
            ),
            201,
          );
        }),
      );

      await tester.pumpWidget(
        buildTestApp(
          orderApiService: orderApi,
          cartLocalDataSource: cartStorage,
        ),
      );
      await tester.pumpAndSettle();
      await _goToCheckoutWithOneItem(tester);

      final placeButton = find.byKey(const ValueKey('place_order_button'));
      await tester.ensureVisible(placeButton);
      await tester.tap(placeButton);
      await tester.pumpAndSettle();

      expect(captured.headers['Authorization'], 'Bearer firebase-token-abc');
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['items'], [
        {'menuItemId': 'meal-chicken-sandwich', 'quantity': 1},
      ]);
      expect(body['customerName'], 'Meresiet Zekiros');
      expect(body['phoneNumber'], '0911223344');
      expect(body['paymentMethod'], 'counter');

      expect(find.text('Order Placed'), findsOneWidget);
      expect(find.text('Order ID: order_900'), findsOneWidget);
      expect(find.text('Pickup Token: B42'), findsOneWidget);
      expect(find.text('Status: pending'), findsOneWidget);
      expect(await cartStorage.loadCart(), isEmpty);
    });

    testWidgets('preserves cart and shows error banner on checkout failure', (
      WidgetTester tester,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      final cartStorage = CartLocalDataSource(preferences: prefs);
      final orderApi = OrderApiService(
        baseUrl: testBaseUrl,
        getAuthToken: () async => 'firebase-token-abc',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'detail': 'Chicken Sandwich is unavailable'}),
            400,
          ),
        ),
      );

      await tester.pumpWidget(
        buildTestApp(
          orderApiService: orderApi,
          cartLocalDataSource: cartStorage,
        ),
      );
      await tester.pumpAndSettle();
      await _goToCheckoutWithOneItem(tester);

      final placeButton = find.byKey(const ValueKey('place_order_button'));
      await tester.ensureVisible(placeButton);
      await tester.tap(placeButton);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('checkout_error_banner')),
        findsOneWidget,
      );
      expect(find.text('Chicken Sandwich is unavailable'), findsWidgets);
      expect(find.text('Order Placed'), findsNothing);
      expect(await cartStorage.loadCart(), hasLength(1));
    });

    testWidgets('shows loading state and prevents duplicate submissions', (
      WidgetTester tester,
    ) async {
      var callCount = 0;
      final completer = Completer<http.Response>();
      final orderApi = OrderApiService(
        baseUrl: testBaseUrl,
        getAuthToken: () async => 'firebase-token-abc',
        client: MockClient((_) {
          callCount++;
          return completer.future;
        }),
      );

      await tester.pumpWidget(buildTestApp(orderApiService: orderApi));
      await tester.pumpAndSettle();
      await _goToCheckoutWithOneItem(tester);

      final placeButton = find.byKey(const ValueKey('place_order_button'));
      await tester.ensureVisible(placeButton);
      await tester.tap(placeButton);
      await tester.pump();

      expect(find.text('Placing Order...'), findsOneWidget);
      await tester.tap(placeButton, warnIfMissed: false);
      await tester.pump();
      expect(callCount, 1);

      completer.complete(
        http.Response(jsonEncode(sampleApiOrderResponse()), 201),
      );
      await tester.pumpAndSettle();

      expect(find.text('Order Placed'), findsOneWidget);
    });

    testWidgets(
      'clears stale checkout error when leaving and returning to Checkout',
      (WidgetTester tester) async {
        final orderApi = OrderApiService(
          baseUrl: testBaseUrl,
          getAuthToken: () async => 'firebase-token-abc',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'detail': 'Chicken Sandwich is unavailable'}),
              400,
            ),
          ),
        );

        await tester.pumpWidget(buildTestApp(orderApiService: orderApi));
        await tester.pumpAndSettle();
        await _goToCheckoutWithOneItem(tester);

        final placeButton = find.byKey(const ValueKey('place_order_button'));
        await tester.ensureVisible(placeButton);
        await tester.tap(placeButton);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('checkout_error_banner')),
          findsOneWidget,
        );

        // Leave Checkout back to Cart, clear the error SnackBar, then return.
        ScaffoldMessenger.of(
          tester.element(find.byKey(const ValueKey('checkout_error_banner'))),
        ).clearSnackBars();
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Cart'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey('proceed_to_checkout_button')));
        await tester.pumpAndSettle();

        expect(find.text('Checkout'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('checkout_error_banner')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'handles HTTP 409 unavailable-item conflict and preserves cart',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final cartStorage = CartLocalDataSource(preferences: prefs);
        final orderApi = OrderApiService(
          baseUrl: testBaseUrl,
          getAuthToken: () async => 'firebase-token-abc',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'detail': "Menu item 'meal-chicken-sandwich' is not available",
              }),
              409,
            ),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            orderApiService: orderApi,
            cartLocalDataSource: cartStorage,
          ),
        );
        await tester.pumpAndSettle();
        await _goToCheckoutWithOneItem(tester);

        final placeButton = find.byKey(const ValueKey('place_order_button'));
        await tester.ensureVisible(placeButton);
        await tester.tap(placeButton);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('checkout_error_banner')),
          findsOneWidget,
        );
        expect(
          find.text("Menu item 'meal-chicken-sandwich' is not available"),
          findsWidgets,
        );
        expect(await cartStorage.loadCart(), hasLength(1));
      },
    );

    testWidgets(
      'handles HTTP 401 unauthorized and preserves cart',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final cartStorage = CartLocalDataSource(preferences: prefs);
        final orderApi = OrderApiService(
          baseUrl: testBaseUrl,
          getAuthToken: () async => 'expired-token',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'detail': 'Invalid or expired Firebase ID token'}),
              401,
            ),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            orderApiService: orderApi,
            cartLocalDataSource: cartStorage,
          ),
        );
        await tester.pumpAndSettle();
        await _goToCheckoutWithOneItem(tester);

        final placeButton = find.byKey(const ValueKey('place_order_button'));
        await tester.ensureVisible(placeButton);
        await tester.tap(placeButton);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('checkout_error_banner')),
          findsOneWidget,
        );
        expect(find.text('Order Placed'), findsNothing);
        expect(await cartStorage.loadCart(), hasLength(1));
      },
    );

    testWidgets(
      'handles HTTP 500 server error and preserves cart',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final cartStorage = CartLocalDataSource(preferences: prefs);
        final orderApi = OrderApiService(
          baseUrl: testBaseUrl,
          getAuthToken: () async => 'firebase-token-abc',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'detail': 'Internal server error'}),
              500,
            ),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            orderApiService: orderApi,
            cartLocalDataSource: cartStorage,
          ),
        );
        await tester.pumpAndSettle();
        await _goToCheckoutWithOneItem(tester);

        final placeButton = find.byKey(const ValueKey('place_order_button'));
        await tester.ensureVisible(placeButton);
        await tester.tap(placeButton);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('checkout_error_banner')),
          findsOneWidget,
        );
        expect(find.text('Order Placed'), findsNothing);
        expect(await cartStorage.loadCart(), hasLength(1));
      },
    );

    testWidgets(
      'handles network failure and preserves cart',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final cartStorage = CartLocalDataSource(preferences: prefs);
        final orderApi = OrderApiService(
          baseUrl: testBaseUrl,
          getAuthToken: () async => 'firebase-token-abc',
          client: MockClient(
            (_) async => throw http.ClientException('Connection refused'),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            orderApiService: orderApi,
            cartLocalDataSource: cartStorage,
          ),
        );
        await tester.pumpAndSettle();
        await _goToCheckoutWithOneItem(tester);

        final placeButton = find.byKey(const ValueKey('place_order_button'));
        await tester.ensureVisible(placeButton);
        await tester.tap(placeButton);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('checkout_error_banner')),
          findsOneWidget,
        );
        expect(find.text('Order Placed'), findsNothing);
        expect(await cartStorage.loadCart(), hasLength(1));
      },
    );

    testWidgets(
      'tapping Track Order after HTTP 201 displays the newly placed API order',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final cartStorage = CartLocalDataSource(preferences: prefs);
        final orderApi = OrderApiService(
          baseUrl: testBaseUrl,
          getAuthToken: () async => 'firebase-token-abc',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode(
                sampleApiOrderResponse(
                  id: 'order_900',
                  pickupToken: 'B42',
                  totalAmount: 150.0,
                  estimatedWaitMinutes: 12,
                  status: 'pending',
                ),
              ),
              201,
            ),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            orderApiService: orderApi,
            cartLocalDataSource: cartStorage,
          ),
        );
        await tester.pumpAndSettle();
        await _goToCheckoutWithOneItem(tester);

        final placeButton = find.byKey(const ValueKey('place_order_button'));
        await tester.ensureVisible(placeButton);
        await tester.tap(placeButton);
        await tester.pumpAndSettle();

        expect(find.text('Order Placed'), findsOneWidget);
        expect(await cartStorage.loadCart(), isEmpty);

        await tester.tap(find.text('Track Order'));
        await tester.pumpAndSettle();

        expect(find.text('Order Tracking'), findsWidgets);
        expect(find.text('Order order_900'), findsOneWidget);
        expect(find.text('PENDING'), findsOneWidget);
        expect(find.text('Pickup token: B42'), findsOneWidget);
        expect(find.text('Estimated wait: ~12 minutes'), findsOneWidget);
        expect(find.text('Order Items'), findsOneWidget);
      },
    );
  });
}
