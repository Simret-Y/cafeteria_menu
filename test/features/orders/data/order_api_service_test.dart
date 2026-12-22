import 'dart:convert';

import 'package:cafeteria_app/core/network/api_exception.dart';
import 'package:cafeteria_app/features/orders/data/datasources/order_api_service.dart';
import 'package:cafeteria_app/features/orders/data/dtos/create_order_request_dto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _sampleFullOrderJson() => {
  'id': 'order_123',
  'userId': 'user_123',
  'customerName': 'Simret',
  'phoneNumber': '0912345678',
  'pickupNote': 'No onions',
  'paymentMethod': 'counter',
  'items': [
    {
      'menuItemId': 'burger_01',
      'name': 'Chicken Burger',
      'unitPrice': 250.0,
      'quantity': 2,
      'subtotal': 500.0,
    },
  ],
  'totalAmount': 500.0,
  'status': 'pending',
  'estimatedWaitMinutes': 15,
  'pickupToken': 'A123',
  'createdAt': '2026-12-22T16:30:00Z',
  'updatedAt': '2026-12-22T16:30:00Z',
};

Map<String, dynamic> _sampleOrderSummaryJson() => {
  'id': 'order_123',
  'userId': 'user_123',
  'totalAmount': 500.0,
  'status': 'pending',
  'estimatedWaitMinutes': 15,
  'pickupToken': 'A123',
  'createdAt': '2026-12-22T16:30:00Z',
  'updatedAt': '2026-12-22T16:30:00Z',
};

void main() {
  const baseUrl = 'http://127.0.0.1:8000/api/v1';

  group('CreateOrderRequestDto', () {
    test('omits null or blank optional fields', () {
      const request = CreateOrderRequestDto(
        items: [OrderItemRequestDto(menuItemId: 'burger_01', quantity: 2)],
        customerName: '   ',
        pickupNote: null,
      );

      expect(request.toJson(), {
        'items': [
          {'menuItemId': 'burger_01', 'quantity': 2},
        ],
      });
    });

    test('includes trimmed optional checkout fields when provided', () {
      const request = CreateOrderRequestDto(
        items: [OrderItemRequestDto(menuItemId: 'burger_01', quantity: 2)],
        customerName: ' Meresiet ',
        phoneNumber: '0911223344',
        pickupNote: 'Mild spice',
        paymentMethod: 'telebirr',
      );

      expect(request.toJson(), {
        'items': [
          {'menuItemId': 'burger_01', 'quantity': 2},
        ],
        'customerName': 'Meresiet',
        'phoneNumber': '0911223344',
        'pickupNote': 'Mild spice',
        'paymentMethod': 'telebirr',
      });
    });
  });

  group('OrderApiService (target contract — pending live verification)', () {
    test('createOrder sends Bearer token and parses 201 full order', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(jsonEncode(_sampleFullOrderJson()), 201);
      });

      final service = OrderApiService(
        client: client,
        baseUrl: baseUrl,
        getAuthToken: () async => 'firebase-id-token',
      );

      final order = await service.createOrder(
        const CreateOrderRequestDto(
          items: [OrderItemRequestDto(menuItemId: 'burger_01', quantity: 2)],
          customerName: 'Simret',
          phoneNumber: '0912345678',
          pickupNote: 'No onions',
          paymentMethod: 'counter',
        ),
      );

      expect(captured.method, 'POST');
      expect(captured.url.toString(), '$baseUrl/orders');
      expect(captured.headers['Authorization'], 'Bearer firebase-id-token');
      expect(captured.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(captured.body)['items'], hasLength(1));

      expect(order.id, 'order_123');
      expect(order.totalAmount, 500.0);
      expect(order.pickupToken, 'A123');
      expect(order.status, 'pending');
      expect(order.items.single.subtotal, 500.0);
      expect(order.createdAt.isUtc, isTrue);
    });

    test('fails fast with unauthorized when token is missing', () async {
      var called = false;
      final client = MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      });

      final service = OrderApiService(
        client: client,
        baseUrl: baseUrl,
        getAuthToken: () async => null,
      );

      await expectLater(
        () => service.fetchOrders(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.unauthorized),
        ),
      );
      expect(called, isFalse);
    });

    test('fetchOrders parses wrapped summary items list', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'items': [_sampleOrderSummaryJson()],
          }),
          200,
        );
      });

      final service = OrderApiService(
        client: client,
        baseUrl: baseUrl,
        getAuthToken: () async => 'token-123',
      );

      final orders = await service.fetchOrders();
      expect(captured.url.toString(), '$baseUrl/orders');
      expect(captured.headers['Authorization'], 'Bearer token-123');
      expect(orders, hasLength(1));
      expect(orders.first.id, 'order_123');
      expect(orders.first.totalAmount, 500.0);
    });

    test('fetchOrderById returns full order response', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode(_sampleFullOrderJson()), 200),
      );
      final service = OrderApiService(
        client: client,
        baseUrl: baseUrl,
        getAuthToken: () async => 'token-123',
      );

      final order = await service.fetchOrderById('order_123');
      expect(order.items.single.name, 'Chicken Burger');
      expect(order.pickupNote, 'No onions');
    });

    test('createOrder maps 400 and 422 FastAPI errors to ApiException', () async {
      final unavailableClient = MockClient(
        (_) async => http.Response(
          jsonEncode({'detail': 'Chicken Burger is unavailable'}),
          400,
        ),
      );
      final unavailableService = OrderApiService(
        client: unavailableClient,
        baseUrl: baseUrl,
        getAuthToken: () async => 'token-123',
      );

      await expectLater(
        () => unavailableService.createOrder(
          const CreateOrderRequestDto(
            items: [OrderItemRequestDto(menuItemId: 'burger_01', quantity: 1)],
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.badRequest)
              .having(
                (e) => e.message,
                'message',
                'Chicken Burger is unavailable',
              ),
        ),
      );

      final validationClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'detail': [
              {
                'loc': ['body', 'items'],
                'msg': 'List should have at least 1 item',
              },
            ],
          }),
          422,
        ),
      );
      final validationService = OrderApiService(
        client: validationClient,
        baseUrl: baseUrl,
        getAuthToken: () async => 'token-123',
      );

      await expectLater(
        () => validationService.createOrder(
          const CreateOrderRequestDto(items: []),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.validationError)
              .having(
                (e) => e.message,
                'message',
                'items: List should have at least 1 item',
              ),
        ),
      );
    });
  });
}
