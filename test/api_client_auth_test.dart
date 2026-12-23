import 'dart:convert';

import 'package:cafeteria_app/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('public requests do not require or attach an ID token', () async {
    var tokenCalls = 0;
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/menu');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response('{"items":[]}', 200);
      }),
      idTokenProvider: ({required forceRefresh}) async {
        tokenCalls++;
        return 'token';
      },
    );
    addTearDown(client.close);

    await client.getJson('menu');

    expect(tokenCalls, 0);
  });

  test('protected requests include the Firebase Bearer token', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer firebase-id-token');
        return http.Response(jsonEncode({'ok': true}), 200);
      }),
      idTokenProvider: ({required forceRefresh}) async {
        expect(forceRefresh, isFalse);
        return 'firebase-id-token';
      },
    );
    addTearDown(client.close);

    await client.postJson('orders', const {}, requiresAuth: true);
  });

  test('refreshes an ID token once after an API 401', () async {
    var requestCount = 0;
    final refreshRequests = <bool>[];
    final client = ApiClient(
      client: MockClient((request) async {
        requestCount++;
        if (requestCount == 1) {
          expect(request.headers['Authorization'], 'Bearer expired-token');
          return http.Response('{"detail":"expired"}', 401);
        }
        expect(request.headers['Authorization'], 'Bearer refreshed-token');
        return http.Response('{"id":"created"}', 201);
      }),
      idTokenProvider: ({required forceRefresh}) async {
        refreshRequests.add(forceRefresh);
        return forceRefresh ? 'refreshed-token' : 'expired-token';
      },
    );
    addTearDown(client.close);

    await client.postJson('orders', const {}, requiresAuth: true);

    expect(requestCount, 2);
    expect(refreshRequests, [false, true]);
  });

  test('refreshes the token once for a protected PATCH after a 401', () async {
    var requestCount = 0;
    final refreshRequests = <bool>[];
    final client = ApiClient(
      client: MockClient((request) async {
        requestCount++;
        expect(request.method, 'PATCH');
        if (requestCount == 1) {
          expect(request.headers['Authorization'], 'Bearer expired-token');
          return http.Response('{"detail":"expired"}', 401);
        }
        expect(request.headers['Authorization'], 'Bearer refreshed-token');
        return http.Response('{"status":"ready"}', 200);
      }),
      idTokenProvider: ({required forceRefresh}) async {
        refreshRequests.add(forceRefresh);
        return forceRefresh ? 'refreshed-token' : 'expired-token';
      },
    );
    addTearDown(client.close);

    await client.patchJson('orders/order-1/status', const {
      'status': 'ready',
    }, requiresAuth: true);

    expect(requestCount, 2);
    expect(refreshRequests, [false, true]);
  });

  test(
    'does not send protected requests when no Firebase user is signed in',
    () async {
      var sent = false;
      final client = ApiClient(
        client: MockClient((_) async {
          sent = true;
          return http.Response('{}', 200);
        }),
        idTokenProvider: ({required forceRefresh}) async => null,
      );
      addTearDown(client.close);

      await expectLater(
        client.postJson('orders', const {}, requiresAuth: true),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 401)
              .having(
                (error) => error.kind,
                'kind',
                ApiExceptionKind.authentication,
              ),
        ),
      );
      expect(sent, isFalse);
    },
  );

  test('surfaces a 401 when a refreshed token is still rejected', () async {
    final client = ApiClient(
      client: MockClient((_) async => http.Response('{}', 401)),
      idTokenProvider: ({required forceRefresh}) async => 'token',
    );
    addTearDown(client.close);

    await expectLater(
      client.postJson('orders', const {}, requiresAuth: true),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having(
              (error) => error.kind,
              'kind',
              ApiExceptionKind.authentication,
            ),
      ),
    );
  });
}
