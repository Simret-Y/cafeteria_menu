import 'dart:convert';

import 'package:cafeteria_app/core/network/api_client.dart';
import 'package:cafeteria_app/core/network/api_client_provider.dart';
import 'package:cafeteria_app/features/staff/presentation/screens/staff_dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _pendingOrder = {
  'id': 'order-1',
  'userId': 'customer-1',
  'customerName': 'Customer One',
  'phoneNumber': '0911223344',
  'pickupNote': '',
  'paymentMethod': 'counter',
  'items': [
    {
      'menuItemId': 'meal-1',
      'name': 'Sandwich',
      'unitPrice': 150.0,
      'quantity': 1,
      'subtotal': 150.0,
    },
  ],
  'totalAmount': 150.0,
  'status': 'pending',
  'estimatedWaitMinutes': 10,
  'pickupToken': 'ABC123',
  'createdAt': '2026-12-23T12:00:00Z',
  'updatedAt': '2026-12-23T12:00:00Z',
};

ApiClient _apiClient(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ApiClient(
    baseUrl: 'http://localhost:8000/api/v1',
    client: MockClient(handler),
    idTokenProvider: ({required forceRefresh}) async => 'staff-token',
  );
}

Widget _app(ApiClient client) => ProviderScope(
  overrides: [apiClientProvider.overrideWithValue(client)],
  child: const MaterialApp(home: StaffDashboardScreen()),
);

void main() {
  testWidgets('staff status changes PATCH FastAPI and update the order card', (
    tester,
  ) async {
    final requests = <String>[];
    final client = _apiClient((request) async {
      requests.add(request.method);
      expect(request.headers['Authorization'], 'Bearer staff-token');
      if (request.method == 'GET') {
        expect(request.url.path, '/api/v1/orders');
        return http.Response(
          jsonEncode({
            'items': [_pendingOrder],
          }),
          200,
        );
      }

      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/v1/orders/order-1/status');
      expect(jsonDecode(request.body), {'status': 'preparing'});
      return http.Response(
        jsonEncode({..._pendingOrder, 'status': 'preparing'}),
        200,
      );
    });
    addTearDown(client.close);

    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    expect(find.text('order-1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('action_preparing')));
    await tester.pumpAndSettle();

    expect(requests, ['GET', 'PATCH']);
    expect(find.text('Preparing'), findsOneWidget);
  });

  testWidgets('staff sees a useful error when status PATCH is forbidden', (
    tester,
  ) async {
    final client = _apiClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'items': [_pendingOrder],
          }),
          200,
        );
      }
      return http.Response('{"detail":"forbidden"}', 403);
    });
    addTearDown(client.close);

    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('action_preparing')));
    await tester.pumpAndSettle();

    expect(
      find.text('Your account is not authorized to perform this order action.'),
      findsOneWidget,
    );
    expect(find.text('Pending'), findsOneWidget);
  });
}
