import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'api_client.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final apiClient = ApiClient(client: http.Client());
  ref.onDispose(apiClient.close);
  return apiClient;
});
