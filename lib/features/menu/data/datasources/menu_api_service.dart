import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../dtos/menu_item_dto.dart';

/// HTTP data source for the public FastAPI Menu endpoints.
class MenuApiService {
  MenuApiService({
    http.Client? client,
    String? baseUrl,
    this.timeout = ApiConfig.defaultTimeout,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.defaultBaseUrl;

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;

  static const Map<String, String> _jsonHeaders = {
    'Accept': 'application/json',
  };

  /// Fetches all menu items from `GET /menu` (`{"items": [...]}`).
  Future<List<MenuItemDto>> fetchMenu() async {
    final uri = ApiConfig.buildUri(_baseUrl, '/menu');
    final response = await _sendGet(uri);

    if (response.statusCode != 200) {
      throw ApiException.fromHttpResponse(response.statusCode, response.body);
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
        throw const FormatException(
          'Expected wrapped object with an "items" list from GET /menu.',
        );
      }
      final rawItems = decoded['items'] as List<dynamic>;
      return rawItems.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Each menu item must be a JSON object.');
        }
        return MenuItemDto.fromJson(item);
      }).toList();
    } on FormatException catch (e) {
      throw ApiException.parse(e.message, e);
    }
  }

  /// Fetches a single menu item from `GET /menu/{id}`.
  Future<MenuItemDto> fetchMenuItemById(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const ApiException(
        type: ApiErrorType.badRequest,
        message: 'Menu item ID cannot be empty.',
      );
    }

    final uri = ApiConfig.buildUri(
      _baseUrl,
      '/menu/${Uri.encodeComponent(trimmedId)}',
    );
    final response = await _sendGet(uri);

    if (response.statusCode != 200) {
      throw ApiException.fromHttpResponse(response.statusCode, response.body);
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object from GET /menu/{id}.');
      }
      return MenuItemDto.fromJson(decoded);
    } on FormatException catch (e) {
      throw ApiException.parse(e.message, e);
    }
  }

  Future<http.Response> _sendGet(Uri uri) async {
    try {
      return await _client.get(uri, headers: _jsonHeaders).timeout(timeout);
    } on TimeoutException catch (e) {
      throw ApiException.timeout(
        'Menu request timed out. Please try again.',
        e,
      );
    } on http.ClientException catch (e) {
      throw ApiException.network(
        'Unable to reach the menu service. Check your connection.',
        e,
      );
    }
  }

  void close() => _client.close();
}
