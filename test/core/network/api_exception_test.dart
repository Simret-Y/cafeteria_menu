import 'dart:convert';

import 'package:cafeteria_app/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiException.fromHttpResponse', () {
    test('parses FastAPI string detail for 404', () {
      final exception = ApiException.fromHttpResponse(
        404,
        jsonEncode({'detail': 'Menu item not found'}),
      );

      expect(exception.type, ApiErrorType.notFound);
      expect(exception.statusCode, 404);
      expect(exception.message, 'Menu item not found');
    });

    test('parses FastAPI structured 422 validation detail list', () {
      final exception = ApiException.fromHttpResponse(
        422,
        jsonEncode({
          'detail': [
            {
              'loc': ['body', 'items', 0, 'quantity'],
              'msg': 'Input should be greater than 0',
              'type': 'greater_than',
            },
            {
              'loc': ['body', 'paymentMethod'],
              'msg': 'Invalid payment method',
            },
          ],
        }),
      );

      expect(exception.type, ApiErrorType.validationError);
      expect(exception.statusCode, 422);
      expect(
        exception.message,
        'quantity: Input should be greater than 0; paymentMethod: Invalid payment method',
      );
    });

    test('maps 400, 401, 409, and 500 with fallback messages on empty body', () {
      final badRequest = ApiException.fromHttpResponse(400, '');
      final unauthorized = ApiException.fromHttpResponse(401, '');
      final conflict = ApiException.fromHttpResponse(409, '');
      final serverError = ApiException.fromHttpResponse(500, 'Internal error');

      expect(badRequest.type, ApiErrorType.badRequest);
      expect(badRequest.message, isNotEmpty);

      expect(unauthorized.type, ApiErrorType.unauthorized);
      expect(unauthorized.message, isNotEmpty);

      expect(conflict.type, ApiErrorType.conflict);
      expect(conflict.statusCode, 409);
      expect(conflict.message, contains('no longer available'));

      expect(serverError.type, ApiErrorType.serverError);
      expect(serverError.message, isNotEmpty);
    });

    test('parses FastAPI 409 conflict detail message', () {
      final conflict = ApiException.fromHttpResponse(
        409,
        jsonEncode({'detail': "Menu item 'burger_01' is not available"}),
      );

      expect(conflict.type, ApiErrorType.conflict);
      expect(conflict.message, "Menu item 'burger_01' is not available");
    });

    test('handles malformed JSON error body without throwing', () {
      final exception = ApiException.fromHttpResponse(502, '{not-json');

      expect(exception.type, ApiErrorType.serverError);
      expect(exception.statusCode, 502);
      expect(exception.message, isNotEmpty);
    });
  });
}
