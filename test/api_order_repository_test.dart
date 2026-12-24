import 'dart:convert';

import 'package:cafeteria_app/core/network/api_client.dart';
import 'package:cafeteria_app/features/cart/data/repositories/api_order_repository.dart';
import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/cart/domain/entities/checkout_order.dart';
import 'package:cafeteria_app/features/cart/domain/repositories/order_repository.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _orderResponse = {
  'id': 'order_a1b2c3',
  'userId': 'anonymous',
  'customerName': 'Customer One',
  'phoneNumber': '0911223344',
  'pickupNote': 'No onions',
  'paymentMethod': 'cbeBirr',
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
  'pickupToken': 'R4X9QW',
  'createdAt': '2026-12-22T18:00:00+00:00',
  'updatedAt': '2026-12-22T18:00:00+00:00',
};

CartItem _cartItem() => CartItem(
  menuItem: const MenuItem(
    id: 'burger_01',
    name: 'Chicken Burger',
    description: 'Fresh chicken burger',
    price: 250,
    imageUrl: '',
    category: 'Fast Food',
    isAvailable: true,
    prepTimeMinutes: 15,
  ),
  quantity: 2,
);

ApiClient _apiClient(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ApiClient(
    baseUrl: 'http://localhost:8000/api/v1',
    client: MockClient(handler),
  );
}

void main() {
  test(
    'sends only checkout fields and parses backend-calculated order data',
    () async {
      final client = _apiClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/orders');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body, {
          'items': [
            {'menuItemId': 'burger_01', 'quantity': 2},
          ],
          'customerName': 'Customer One',
          'phoneNumber': '0911223344',
          'pickupNote': 'No onions',
          'paymentMethod': 'cbeBirr',
        });
        expect(body.containsKey('totalAmount'), isFalse);
        expect(
          (body['items'] as List).single.containsKey('unitPrice'),
          isFalse,
        );
        return http.Response(
          jsonEncode(_orderResponse),
          201,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);

      final order = await ApiOrderRepository(client).submitOrder(
        items: [_cartItem()],
        customerName: 'Customer One',
        phoneNumber: '0911223344',
        pickupNote: 'No onions',
        paymentMethod: PaymentMethod.cbeBirr,
      );

      expect(order.orderId, 'order_a1b2c3');
      expect(order.userId, 'anonymous');
      expect(order.totalPrice, 500);
      expect(order.status, 'pending');
      expect(order.estimatedWaitMinutes, 15);
      expect(order.pickupToken, 'R4X9QW');
      expect(
        order.createdAt.toUtc().toIso8601String(),
        '2026-12-22T18:00:00.000Z',
      );
      expect(order.updatedAt.toUtc(), order.createdAt.toUtc());
      expect(order.items.single.menuItemId, 'burger_01');
      expect(order.items.single.unitPrice, 250);
      expect(order.items.single.subtotal, 500);
      expect(order.paymentMethod, PaymentMethod.cbeBirr);
    },
  );

  for (final (statusCode, expectedMessage) in [
    (404, 'no longer exists'),
    (409, 'no longer available'),
    (422, 'were rejected'),
    (503, 'temporarily unavailable'),
  ]) {
    test('maps HTTP $statusCode to a useful checkout message', () async {
      final client = _apiClient(
        (_) async => http.Response('{"detail":"error"}', statusCode),
      );
      addTearDown(client.close);

      await expectLater(
        ApiOrderRepository(client).submitOrder(
          items: [_cartItem()],
          customerName: 'Customer One',
          phoneNumber: '0911223344',
          pickupNote: '',
          paymentMethod: PaymentMethod.counter,
        ),
        throwsA(
          isA<OrderSubmissionException>().having(
            (error) => error.message,
            'message',
            contains(expectedMessage),
          ),
        ),
      );
    });
  }

  test('maps network failures to an understandable message', () async {
    final client = _apiClient(
      (request) async =>
          throw http.ClientException('connection refused', request.url),
    );
    addTearDown(client.close);

    await expectLater(
      ApiOrderRepository(client).submitOrder(
        items: [_cartItem()],
        customerName: 'Customer One',
        phoneNumber: '0911223344',
        pickupNote: '',
        paymentMethod: PaymentMethod.counter,
      ),
      throwsA(
        isA<OrderSubmissionException>().having(
          (error) => error.message,
          'message',
          contains('Check your connection'),
        ),
      ),
    );
  });
}
