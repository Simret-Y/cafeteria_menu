import 'dart:convert';

import 'package:cafeteria_app/core/network/api_client.dart';
import 'package:cafeteria_app/core/network/api_client_provider.dart';
import 'package:cafeteria_app/features/menu/data/repositories/api_menu_repository.dart';
import 'package:cafeteria_app/features/menu/presentation/providers/menu_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _menuItem = {
  'id': 'burger_01',
  'name': 'Chicken Burger',
  'description': 'Fresh chicken burger',
  'price': 250.0,
  'imageUrl': null,
  'category': 'Fast Food',
  'isAvailable': true,
  'preparationTime': 15,
};

ApiClient _clientWith(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ApiClient(
    baseUrl: 'http://127.0.0.1:8000/api/v1',
    client: MockClient(handler),
  );
}

void main() {
  group('ApiMenuRepository', () {
    test('parses the wrapped response and maps preparation time', () async {
      final client = _clientWith((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/menu');
        return http.Response(
          jsonEncode({
            'items': [
              _menuItem,
              {
                ..._menuItem,
                'id': 'pizza_01',
                'imageUrl': 'https://cdn.example.test/pizza.jpg',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);

      final items = await ApiMenuRepository(client).fetchMenuItems();

      expect(items, hasLength(2));
      expect(items.first.id, 'burger_01');
      expect(items.first.prepTimeMinutes, 15);
      expect(items.first.imageUrl, isEmpty);
      expect(items.first.remoteImageUrl, isNull);
      expect(items.last.imageUrl, isNot('https://cdn.example.test/pizza.jpg'));
      expect(items.last.remoteImageUrl, 'https://cdn.example.test/pizza.jpg');
    });

    test('returns an empty list for an empty menu response', () async {
      final client = _clientWith(
        (_) async => http.Response('{"items":[]}', 200),
      );
      addTearDown(client.close);

      expect(await ApiMenuRepository(client).fetchMenuItems(), isEmpty);
    });

    test('surfaces network errors', () async {
      final client = _clientWith(
        (request) async =>
            throw http.ClientException('connection refused', request.url),
      );
      addTearDown(client.close);

      await expectLater(
        ApiMenuRepository(client).fetchMenuItems(),
        throwsA(isA<ApiException>()),
      );
    });

    test(
      'surfaces unsuccessful HTTP responses with their status code',
      () async {
        final client = _clientWith(
          (_) async => http.Response('{"detail":"unavailable"}', 503),
        );
        addTearDown(client.close);

        await expectLater(
          ApiMenuRepository(client).fetchMenuItems(),
          throwsA(
            isA<ApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              503,
            ),
          ),
        );
      },
    );

    test('surfaces invalid JSON responses', () async {
      final client = _clientWith((_) async => http.Response('{invalid', 200));
      addTearDown(client.close);

      await expectLater(
        ApiMenuRepository(client).fetchMenuItems(),
        throwsA(isA<ApiException>()),
      );
    });
  });

  test(
    'menuItemsProvider loads asynchronously through the API repository',
    () async {
      final client = _clientWith(
        (_) async => http.Response(
          jsonEncode({
            'items': [_menuItem],
          }),
          200,
        ),
      );
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(client)],
      );
      addTearDown(container.dispose);
      addTearDown(client.close);

      final items = await container.read(menuItemsProvider.future);

      expect(items.single.id, 'burger_01');
    },
  );
}
