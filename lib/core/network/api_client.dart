import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiClient {
  ApiClient({
    this.baseUrl = defaultBaseUrl,
    required this.client,
    this.requestTimeout = const Duration(seconds: 10),
  });

  static const defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api/v1',
  );

  final String baseUrl;
  final http.Client client;
  final Duration requestTimeout;

  void close() => client.close();

  Future<Object?> getJson(String path) {
    return _request(
      path,
      () => client.get(_buildUri(path), headers: _jsonHeaders),
    );
  }

  Future<Object?> postJson(String path, Object? body) {
    return _request(
      path,
      () => client.post(
        _buildUri(path),
        headers: _jsonHeaders,
        body: jsonEncode(body),
      ),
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
    Future<http.Response> Function() send,
  ) async {
    late final http.Response response;
    try {
      response = await send().timeout(requestTimeout);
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

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Request to "$path" failed with HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
        kind: ApiExceptionKind.http,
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
}

enum ApiExceptionKind { unknown, network, timeout, http, invalidJson }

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
