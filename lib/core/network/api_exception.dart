import 'dart:convert';

/// Error categories returned by API services.
enum ApiErrorType {
  badRequest,
  unauthorized,
  notFound,
  conflict,
  validationError,
  serverError,
  network,
  timeout,
  parse,
  unexpected,
}

/// Typed exception for FastAPI REST communication failures.
class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.message,
    this.statusCode,
    this.cause,
  });

  const ApiException.network([
    this.message = 'Unable to reach the server. Check your connection.',
    this.cause,
  ]) : type = ApiErrorType.network,
       statusCode = null;

  const ApiException.timeout([
    this.message = 'The request timed out. Please try again.',
    this.cause,
  ]) : type = ApiErrorType.timeout,
       statusCode = null;

  const ApiException.parse([
    this.message = 'Received an unexpected response from the server.',
    this.cause,
  ]) : type = ApiErrorType.parse,
       statusCode = null;

  const ApiException.unauthorized([
    this.message = 'Authentication required. Please sign in again.',
    this.cause,
  ]) : type = ApiErrorType.unauthorized,
       statusCode = 401;

  /// Builds an [ApiException] from an HTTP error status and FastAPI body.
  ///
  /// Handles both string `{"detail": "..."}` errors and structured FastAPI
  /// `422` validation `{"detail": [{"loc": [...], "msg": "..."}]}` payloads.
  factory ApiException.fromHttpResponse(int statusCode, String body) {
    final type = _typeForStatus(statusCode);
    final parsedDetail = _extractFastApiDetail(body);
    return ApiException(
      type: type,
      statusCode: statusCode,
      message: parsedDetail ?? _defaultMessageForStatus(statusCode),
    );
  }

  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final Object? cause;

  static ApiErrorType _typeForStatus(int statusCode) {
    if (statusCode == 400) return ApiErrorType.badRequest;
    if (statusCode == 401 || statusCode == 403) {
      return ApiErrorType.unauthorized;
    }
    if (statusCode == 404) return ApiErrorType.notFound;
    if (statusCode == 409) return ApiErrorType.conflict;
    if (statusCode == 422) return ApiErrorType.validationError;
    if (statusCode >= 500) return ApiErrorType.serverError;
    return ApiErrorType.unexpected;
  }

  static String _defaultMessageForStatus(int statusCode) {
    return switch (statusCode) {
      400 => 'The request could not be completed.',
      401 || 403 => 'Authentication required. Please sign in again.',
      404 => 'The requested resource was not found.',
      409 => 'One or more items in your cart are no longer available.',
      422 => 'Please check the submitted information and try again.',
      >= 500 => 'The server encountered an error. Please try again later.',
      _ => 'Request failed with status code $statusCode.',
    };
  }

  static String? _extractFastApiDetail(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return null;

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) return null;
      final detail = decoded['detail'];

      if (detail is String && detail.trim().isNotEmpty) {
        return detail.trim();
      }

      if (detail is List && detail.isNotEmpty) {
        final messages = <String>[];
        for (final entry in detail) {
          if (entry is String && entry.trim().isNotEmpty) {
            messages.add(entry.trim());
          } else if (entry is Map<String, dynamic>) {
            final msg = entry['msg'];
            if (msg is String && msg.trim().isNotEmpty) {
              final loc = entry['loc'];
              final field = loc is List && loc.isNotEmpty
                  ? loc.last.toString()
                  : null;
              messages.add(field != null ? '$field: ${msg.trim()}' : msg.trim());
            }
          }
        }
        if (messages.isNotEmpty) {
          return messages.join('; ');
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  @override
  String toString() =>
      'ApiException(type: $type, statusCode: $statusCode, message: $message)';
}
