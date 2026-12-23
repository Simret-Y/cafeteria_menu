import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks whether an authentication request is currently in flight.
///
/// Ready for wiring once Tinsae's Firebase `AuthRepository` is merged.
class AuthSubmittingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setSubmitting(bool value) => state = value;
}

final authSubmittingProvider =
    NotifierProvider<AuthSubmittingNotifier, bool>(
      AuthSubmittingNotifier.new,
    );

/// Holds the latest user-facing authentication error message, if any.
///
/// Ready to receive messages from `AuthErrorMapper.messageForCode(...)`.
class AuthErrorMessageNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setError(String? message) => state = message;

  void clear() => state = null;
}

final authErrorMessageProvider =
    NotifierProvider<AuthErrorMessageNotifier, String?>(
      AuthErrorMessageNotifier.new,
    );
