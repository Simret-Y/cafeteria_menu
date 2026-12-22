import 'package:cafeteria_app/core/network/api_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiConfig.buildUri', () {
    test('joins base URL and path without duplicate slashes', () {
      expect(
        ApiConfig.buildUri('http://127.0.0.1:8000/api/v1/', '/menu').toString(),
        'http://127.0.0.1:8000/api/v1/menu',
      );
      expect(
        ApiConfig.buildUri('http://127.0.0.1:8000/api/v1', 'orders/123')
            .toString(),
        'http://127.0.0.1:8000/api/v1/orders/123',
      );
    });

    test('exposes expected Web and Android emulator base URLs', () {
      expect(ApiConfig.webBaseUrl, 'http://127.0.0.1:8000/api/v1');
      expect(ApiConfig.androidEmulatorBaseUrl, 'http://10.0.2.2:8000/api/v1');
    });
  });
}
