import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

typedef IdTokenProvider = Future<String?> Function({
  required bool forceRefresh,
});

class ApiClient {
  ApiClient({
    this.baseUrl = defaultBaseUrl,
    required this.client,
    this.idTokenProvider,
    this.requestTimeout = const Duration(seconds: 10),
  });

  static const defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api/v1',
  );

  final String baseUrl;
  final http.Client client;
  final IdTokenProvider? idTokenProvider;
  final Duration requestTimeout;

  void close() => client.close();

  Future<Object?> getJson(String path, {bool requiresAuth = false}) {
    return _request(
      path,
      (headers) => client.get(_buildUri(path), headers: headers),
      requiresAuth: requiresAuth,
    );
  }

  Future<Object?> postJson(
    String path,
    Object? body, {
    bool requiresAuth = false,
  }) {
    return _request(
      path,
      (headers) => client.post(
        _buildUri(path),
        headers: headers,
        body: jsonEncode(body),
      ),
      requiresAuth: requiresAuth,
    );
  }

  Future<Object?> patchJson(
    String path,
    Object? body, {
    bool requiresAuth = false,
  }) {
    return _request(
      path,
      (headers) => client.patch(
        _buildUri(path),
        headers: headers,
        body: jsonEncode(body),
      ),
      requiresAuth: requiresAuth,
    );
  }

  Map<String, String> get _jsonHeaders => const {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Uri _buildUri(String path) {
    final normalizedBaseUrl = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    final relativePath = path.startsWith('/') ? path.substring(1) : path;
    return Uri.parse(normalizedBaseUrl).resolve(relativePath);
  }

  Future<Object?> _request(
    String path,
    Future<http.Response> Function(Map<String, String> headers) send, {
    required bool requiresAuth,
  }) async {
    final headers = await _headers(path, requiresAuth: requiresAuth);
    late http.Response response;
    try {
      response = await send(headers).timeout(requestTimeout);
    } on TimeoutException {
      throw ApiException(
        'Request to "$path" timed out.',
        kind: ApiExceptionKind.timeout,
      );
    } on http.ClientException catch (error) {
      throw ApiException(
        'Network error while requesting "$path": $error',
        kind: ApiExceptionKind.network,
      );
    }

    if (response.statusCode == 401 && requiresAuth && idTokenProvider != null) {
      final refreshedHeaders = await _headers(
        path,
        requiresAuth: true,
        forceRefresh: true,
      );
      try {
        response = await send(refreshedHeaders).timeout(requestTimeout);
      } on TimeoutException {
        throw ApiException(
          'Request to "$path" timed out.',
          kind: ApiExceptionKind.timeout,
        );
      } on http.ClientException catch (error) {
        throw ApiException(
          'Network error while requesting "$path": $error',
          kind: ApiExceptionKind.network,
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Request to "$path" failed with HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
        kind: response.statusCode == 401
            ? ApiExceptionKind.authentication
            : ApiExceptionKind.http,
      );
    }

    try {
      return jsonDecode(response.body);
    } on FormatException catch (error) {
      throw ApiException(
        'Invalid JSON response from "$path": $error',
        kind: ApiExceptionKind.invalidJson,
      );
    }
  }

  Future<Map<String, String>> _headers(
    String path, {
    required bool requiresAuth,
    bool forceRefresh = false,
  }) async {
    if (!requiresAuth) return _jsonHeaders;
    final provider = idTokenProvider;
    if (provider == null) {
      throw ApiException(
        'Sign in is required to request "$path".',
        statusCode: 401,
        kind: ApiExceptionKind.authentication,
      );
    }

    late final String? token;
    try {
      token = await provider(forceRefresh: forceRefresh);
    } on ApiTokenException catch (error) {
      throw ApiException(
        error.message,
        statusCode: 401,
        kind: ApiExceptionKind.authentication,
      );
    }
    if (token == null || token.isEmpty) {
      throw ApiException(
        'Sign in is required to request "$path".',
        statusCode: 401,
        kind: ApiExceptionKind.authentication,
      );
    }
    return {..._jsonHeaders, 'Authorization': 'Bearer $token'};
  }
}

enum ApiExceptionKind {
  unknown,
  network,
  timeout,
  http,
  authentication,
  invalidJson,
}

class ApiTokenException implements Exception {
  const ApiTokenException(this.message);

  final String message;
}

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.kind = ApiExceptionKind.unknown,
  });

  final String message;
  final int? statusCode;
  final ApiExceptionKind kind;

  @override
  String toString() => message;
}
