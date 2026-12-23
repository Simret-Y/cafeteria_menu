import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../features/auth/presentation/providers/auth_providers.dart';
import 'api_client.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final apiClient = ApiClient(
    client: http.Client(),
    idTokenProvider: ({required bool forceRefresh}) async {
      try {
        return await ref
            .read(authRepositoryProvider)
            .getIdToken(forceRefresh: forceRefresh);
      } on FirebaseAuthException {
        throw const ApiTokenException(
          'Your session could not be verified. Sign in again.',
        );
      }
    },
  );
  ref.onDispose(apiClient.close);
  return apiClient;
});
