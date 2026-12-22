import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/order_api_service.dart';

/// Injectable Firebase ID token provider for protected Order API endpoints.
///
/// Defaults to the active Firebase Auth user's ID token via
/// [authRepositoryProvider]. Override in tests to inject fake tokens.
final authTokenProvider = Provider<AuthTokenProvider>(
  (ref) => () => ref.read(authRepositoryProvider).getIdToken(),
);

/// Provides the FastAPI [OrderApiService] wired to [authTokenProvider].
final orderApiServiceProvider = Provider<OrderApiService>((ref) {
  final service = OrderApiService(
    getAuthToken: ref.watch(authTokenProvider),
  );
  ref.onDispose(service.close);
  return service;
});

/// Tracks whether a checkout order submission is currently in flight.
class OrderSubmissionLoadingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setSubmitting(bool value) => state = value;
}

final isSubmittingOrderProvider =
    NotifierProvider<OrderSubmissionLoadingNotifier, bool>(
      OrderSubmissionLoadingNotifier.new,
    );

/// Stores the latest user-facing checkout submission error, if any.
class CheckoutErrorNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setError(String? message) => state = message;

  void clear() => state = null;
}

final checkoutErrorProvider =
    NotifierProvider.autoDispose<CheckoutErrorNotifier, String?>(
      CheckoutErrorNotifier.new,
    );
