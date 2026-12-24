import 'package:cafeteria_app/features/auth/presentation/utils/auth_error_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthErrorMapper', () {
    test('maps common Firebase Auth codes to friendly messages', () {
      expect(
        AuthErrorMapper.messageForCode('invalid-credential'),
        contains('Invalid email or password'),
      );
      expect(
        AuthErrorMapper.messageForCode('invalid-login-credentials'),
        contains('Invalid email or password'),
      );
      expect(
        AuthErrorMapper.messageForCode('wrong-password'),
        contains('Invalid email or password'),
      );
      expect(
        AuthErrorMapper.messageForCode('user-not-found'),
        contains('Invalid email or password'),
      );
      expect(
        AuthErrorMapper.messageForCode('EMAIL-ALREADY-IN-USE '),
        contains('already exists'),
      );
      expect(
        AuthErrorMapper.messageForCode('weak-password'),
        contains('too weak'),
      );
      expect(
        AuthErrorMapper.messageForCode('network-request-failed'),
        contains('Network error'),
      );
      expect(
        AuthErrorMapper.messageForCode('user-disabled'),
        contains('disabled'),
      );
      expect(
        AuthErrorMapper.messageForCode('too-many-requests'),
        contains('Too many attempts'),
      );
      expect(
        AuthErrorMapper.messageForCode('operation-not-allowed'),
        contains('not enabled'),
      );
      expect(
        AuthErrorMapper.messageForCode('requires-recent-login'),
        contains('sign in again'),
      );
    });

    test('returns generic message for unknown codes', () {
      expect(
        AuthErrorMapper.messageForCode('some-unknown-code'),
        AuthErrorMapper.genericMessage,
      );
    });
  });
}
