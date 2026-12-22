import 'package:flutter/foundation.dart';

/// Base URL and timeout settings for the FastAPI backend.
abstract final class ApiConfig {
  static const String webBaseUrl = 'http://127.0.0.1:8000/api/v1';
  static const String androidEmulatorBaseUrl = 'http://10.0.2.2:8000/api/v1';
  static const Duration defaultTimeout = Duration(seconds: 15);

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Resolves the active API base URL.
  ///
  /// Uses `--dart-define=API_BASE_URL=...` when provided; otherwise selects
  /// the Android emulator loopback address on Android and localhost elsewhere.
  static String get defaultBaseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _normalizeBaseUrl(_envBaseUrl);
    }
    if (kIsWeb) {
      return webBaseUrl;
    }
    return defaultTargetPlatform == TargetPlatform.android
        ? androidEmulatorBaseUrl
        : webBaseUrl;
  }

  /// Joins [baseUrl] and [path] without duplicate or missing slashes.
  static Uri buildUri(String baseUrl, String path) {
    final normalizedBase = _normalizeBaseUrl(baseUrl);
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$normalizedBase$normalizedPath');
  }

  static String _normalizeBaseUrl(String baseUrl) {
    final trimmed = baseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
