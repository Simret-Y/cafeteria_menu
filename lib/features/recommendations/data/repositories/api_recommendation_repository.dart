import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/models/recommendation_models.dart';
import '../../domain/repositories/recommendation_repository.dart';

typedef RecommendationAuthTokenProvider = Future<String?> Function();

class ApiRecommendationRepository implements RecommendationRepository {
  ApiRecommendationRepository({
    required this.getAuthToken,
    http.Client? client,
    String? baseUrl,
    this.timeout = ApiConfig.defaultTimeout,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.defaultBaseUrl;

  final RecommendationAuthTokenProvider getAuthToken;
  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;

  @override
  Future<RecommendationResponse> getRecommendations(
    RecommendationRequest request,
  ) async {
    request.validate();
    final token = (await getAuthToken())?.trim();
    if (token == null || token.isEmpty) {
      throw const ApiException.unauthorized();
    }

    final uri = ApiConfig.buildUri(_baseUrl, '/recommendations');
    late final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(request.toJson()),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const ApiException.timeout(
        'Recommendation request timed out. Please try again.',
      );
    } on http.ClientException {
      throw const ApiException.network(
        'Unable to reach the recommendation service. Check your connection.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException.fromHttpResponse(response.statusCode, response.body);
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a recommendation JSON object.');
      }

      final rawItems = decoded['items'];
      final sourceValue = decoded['source'];
      if (rawItems is! List || sourceValue is! String) {
        throw const FormatException(
          'Expected items and source fields in the response.',
        );
      }

      final source = switch (sourceValue) {
        'gemini' => RecommendationSource.gemini,
        'fallback' => RecommendationSource.fallback,
        _ => null,
      };
      if (source == null) {
        throw const FormatException('Unsupported recommendation source.');
      }

      final items = rawItems.map((entry) {
        if (entry is! Map<String, dynamic>) {
          throw const FormatException(
            'Each recommendation item must be a JSON object.',
          );
        }
        return RecommendationItem.fromJson(entry);
      }).toList();

      return RecommendationResponse(items: items, source: source);
    } on FormatException catch (error) {
      throw ApiException.parse(
        'The recommendation service returned an invalid response.',
        error,
      );
    }
  }

  void close() => _client.close();
}
