// Order API client matching the agreed FastAPI contract (POST /orders,
// GET /orders, GET /orders/{id}). Covered by unit and widget tests with mocked
// HTTP responses; live end-to-end verification against a running FastAPI server
// and verified Firebase ID token is still pending.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../dtos/create_order_request_dto.dart';
import '../dtos/order_response_dto.dart';

/// Callback supplying the active Firebase ID token for protected endpoints.
typedef AuthTokenProvider = Future<String?> Function();

/// HTTP data source for the authenticated FastAPI Order endpoints.
class OrderApiService {
  OrderApiService({
    required this._getAuthToken,
    http.Client? client,
    String? baseUrl,
    this.timeout = ApiConfig.defaultTimeout,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.defaultBaseUrl;

  final AuthTokenProvider _getAuthToken;
  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;

  /// Submits a new order via `POST /orders` (expects HTTP `201`).
  Future<OrderResponseDto> createOrder(CreateOrderRequestDto request) async {
    final headers = await _authorizedHeaders(includeJsonContentType: true);
    final uri = ApiConfig.buildUri(_baseUrl, '/orders');

    final response = await _execute(
      () => _client
          .post(uri, headers: headers, body: jsonEncode(request.toJson()))
          .timeout(timeout),
      timeoutMessage: 'Order submission timed out. Please check your orders.',
    );

    if (response.statusCode != 201) {
      throw ApiException.fromHttpResponse(response.statusCode, response.body);
    }

    return _parseFullOrder(response.body, 'POST /orders');
  }

  /// Fetches the authenticated customer's orders via `GET /orders`.
  Future<List<OrderSummaryResponseDto>> fetchOrders() async {
    final headers = await _authorizedHeaders();
    final uri = ApiConfig.buildUri(_baseUrl, '/orders');

    final response = await _execute(
      () => _client.get(uri, headers: headers).timeout(timeout),
      timeoutMessage: 'Loading orders timed out. Please try again.',
    );

    if (response.statusCode != 200) {
      throw ApiException.fromHttpResponse(response.statusCode, response.body);
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
        throw const FormatException(
          'Expected wrapped object with an "items" list from GET /orders.',
        );
      }
      final rawItems = decoded['items'] as List<dynamic>;
      return rawItems.map((entry) {
        if (entry is! Map<String, dynamic>) {
          throw const FormatException(
            'Each order summary must be a JSON object.',
          );
        }
        return OrderSummaryResponseDto.fromJson(entry);
      }).toList();
    } on FormatException catch (e) {
      throw ApiException.parse(e.message, e);
    }
  }

  /// Fetches full details for a single order via `GET /orders/{id}`.
  Future<OrderResponseDto> fetchOrderById(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const ApiException(
        type: ApiErrorType.badRequest,
        message: 'Order ID cannot be empty.',
      );
    }

    final headers = await _authorizedHeaders();
    final uri = ApiConfig.buildUri(
      _baseUrl,
      '/orders/${Uri.encodeComponent(trimmedId)}',
    );

    final response = await _execute(
      () => _client.get(uri, headers: headers).timeout(timeout),
      timeoutMessage: 'Loading order details timed out. Please try again.',
    );

    if (response.statusCode != 200) {
      throw ApiException.fromHttpResponse(response.statusCode, response.body);
    }

    return _parseFullOrder(response.body, 'GET /orders/{id}');
  }

  OrderResponseDto _parseFullOrder(String body, String endpointLabel) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw FormatException('Expected a JSON object from $endpointLabel.');
      }
      return OrderResponseDto.fromJson(decoded);
    } on FormatException catch (e) {
      throw ApiException.parse(e.message, e);
    }
  }

  Future<Map<String, String>> _authorizedHeaders({
    bool includeJsonContentType = false,
  }) async {
    final token = (await _getAuthToken())?.trim();
    if (token == null || token.isEmpty) {
      throw const ApiException.unauthorized();
    }

    return {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
      if (includeJsonContentType) 'Content-Type': 'application/json',
    };
  }

  Future<http.Response> _execute(
    Future<http.Response> Function() action, {
    required String timeoutMessage,
  }) async {
    try {
      return await action();
    } on TimeoutException catch (e) {
      throw ApiException.timeout(timeoutMessage, e);
    } on http.ClientException catch (e) {
      throw ApiException.network(
        'Unable to reach the order service. Check your connection.',
        e,
      );
    }
  }

  void close() => _client.close();
}
