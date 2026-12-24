/// Maps standard Firebase Auth error codes to user-friendly messages.
///
/// Decoupled from `firebase_auth` so it can be unit-tested and reused once
/// Tinsae's Firebase Auth repository is merged.
abstract final class AuthErrorMapper {
  static const String genericMessage =
      'Authentication failed. Please try again.';

  static String messageForCode(String code) {
    final normalized = code.trim().toLowerCase();
    return switch (normalized) {
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'wrong-password' ||
      'user-not-found' => 'Invalid email or password. Please try again.',
      'invalid-email' => 'Please enter a valid email address.',
      'email-already-in-use' =>
        'An account already exists with this email address.',
      'weak-password' =>
        'This password is too weak. Use at least 6 characters.',
      'user-disabled' =>
        'This account has been disabled. Please contact cafeteria staff.',
      'too-many-requests' =>
        'Too many attempts. Please wait a moment and try again.',
      'network-request-failed' =>
        'Network error. Check your internet connection and try again.',
      'operation-not-allowed' =>
        'Email/password sign-in is not enabled right now.',
      'requires-recent-login' =>
        'Please sign in again before completing this action.',
      _ => genericMessage,
    };
  }
}
