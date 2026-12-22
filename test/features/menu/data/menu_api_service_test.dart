import 'dart:convert';

import 'package:cafeteria_app/core/network/api_exception.dart';
import 'package:cafeteria_app/features/menu/data/datasources/menu_api_service.dart';
import 'package:cafeteria_app/features/menu/data/dtos/menu_item_dto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _sampleMenuJson({
  String id = 'burger_01',
  Object? imageUrl,
  int preparationTime = 15,
}) => {
  'id': id,
  'name': 'Chicken Burger',
  'description': 'Fresh chicken burger',
  'price': 250.0,
  'imageUrl': imageUrl,
  'category': 'Fast Food',
  'isAvailable': true,
  'preparationTime': preparationTime,
};

void main() {
  const baseUrl = 'http://127.0.0.1:8000/api/v1';

  group('MenuItemDto', () {
    test('parses valid payload with nullable imageUrl and integer prep time', () {
      final dto = MenuItemDto.fromJson(_sampleMenuJson(imageUrl: null));

      expect(dto.id, 'burger_01');
      expect(dto.name, 'Chicken Burger');
      expect(dto.price, 250.0);
      expect(dto.imageUrl, isNull);
      expect(dto.category, 'Fast Food');
      expect(dto.isAvailable, isTrue);
      expect(dto.preparationTime, 15);

      final domain = dto.toDomain();
      expect(domain.id, 'burger_01');
      expect(domain.imageUrl, isNull);
      expect(domain.prepTimeMinutes, 15);
    });

    test('preserves HTTP imageUrl in DTO and maps it to domain', () {
      const url = 'https://cdn.example.com/burger.jpg';
      final dto = MenuItemDto.fromJson(_sampleMenuJson(imageUrl: url));

      expect(dto.imageUrl, url);
      expect(dto.toDomain().imageUrl, url);
    });

    test('accepts integer price values from JSON', () {
      final json = _sampleMenuJson()..['price'] = 250;
      final dto = MenuItemDto.fromJson(json);

      expect(dto.price, 250.0);
    });

    test('throws FormatException when preparationTime is missing or wrong type', () {
      final json = _sampleMenuJson()..['preparationTime'] = '15';
      expect(
        () => MenuItemDto.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('MenuApiService', () {
    test('fetchMenu parses wrapped items list from GET /menu', () async {
      late Uri requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'items': [
              _sampleMenuJson(id: 'burger_01', imageUrl: null),
              _sampleMenuJson(
                id: 'drink_01',
                imageUrl: 'https://cdn.example.com/drink.png',
                preparationTime: 5,
              ),
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = MenuApiService(client: client, baseUrl: baseUrl);
      final items = await service.fetchMenu();

      expect(requestedUri.toString(), '$baseUrl/menu');
      expect(items, hasLength(2));
      expect(items.first.id, 'burger_01');
      expect(items.first.imageUrl, isNull);
      expect(items.last.preparationTime, 5);
    });

    test('fetchMenu handles empty items list', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode({'items': []}), 200),
      );
      final service = MenuApiService(client: client, baseUrl: baseUrl);

      expect(await service.fetchMenu(), isEmpty);
    });

    test('fetchMenu throws ApiException.parse on unwrapped bare array', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode([_sampleMenuJson()]), 200),
      );
      final service = MenuApiService(client: client, baseUrl: baseUrl);

      expect(
        () => service.fetchMenu(),
        throwsA(
          isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.parse),
        ),
      );
    });

    test('fetchMenuItemById calls encoded endpoint and returns DTO', () async {
      late Uri requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(jsonEncode(_sampleMenuJson(id: 'burger_01')), 200);
      });
      final service = MenuApiService(client: client, baseUrl: baseUrl);

      final item = await service.fetchMenuItemById('burger_01');
      expect(requestedUri.toString(), '$baseUrl/menu/burger_01');
      expect(item.name, 'Chicken Burger');
    });

    test('fetchMenuItemById maps 404 FastAPI detail to ApiException.notFound', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'detail': 'Menu item not found'}),
          404,
        ),
      );
      final service = MenuApiService(client: client, baseUrl: baseUrl);

      expect(
        () => service.fetchMenuItemById('missing'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.notFound)
              .having((e) => e.message, 'message', 'Menu item not found'),
        ),
      );
    });

    test('fetchMenu maps timeout to ApiException.timeout', () async {
      final client = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        return http.Response('{}', 200);
      });
      final service = MenuApiService(
        client: client,
        baseUrl: baseUrl,
        timeout: const Duration(milliseconds: 10),
      );

      expect(
        () => service.fetchMenu(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.timeout),
        ),
      );
    });

    test('fetchMenu maps ClientException to ApiException.network', () async {
      final client = MockClient(
        (_) async => throw http.ClientException('Connection refused'),
      );
      final service = MenuApiService(client: client, baseUrl: baseUrl);

      expect(
        () => service.fetchMenu(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.network),
        ),
      );
    });
  });
}
