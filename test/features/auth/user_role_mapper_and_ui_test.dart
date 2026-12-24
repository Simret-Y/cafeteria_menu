import 'package:cafeteria_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:cafeteria_app/features/auth/presentation/providers/auth_ui_state_providers.dart';
import 'package:cafeteria_app/features/auth/presentation/screens/login_screen.dart';
import 'package:cafeteria_app/features/auth/presentation/utils/user_role_mapper.dart';
import 'package:cafeteria_app/features/auth/presentation/widgets/auth_error_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserRoleMapper', () {
    test('maps Firestore role strings and defaults unknown values to customer', () {
      expect(UserRoleMapper.fromString('customer'), UserRole.customer);
      expect(UserRoleMapper.fromString(' staff '), UserRole.staff);
      expect(UserRoleMapper.fromString('MANAGER'), UserRole.manager);
      expect(UserRoleMapper.fromString('unknown'), UserRole.customer);
      expect(UserRoleMapper.fromString(null), UserRole.customer);

      expect(UserRoleMapper.toRoleString(UserRole.customer), 'customer');
      expect(UserRoleMapper.toRoleString(UserRole.staff), 'staff');
      expect(UserRoleMapper.toRoleString(UserRole.manager), 'manager');
    });
  });

  group('AuthErrorBanner & auth UI state prep', () {
    testWidgets('hides when null/blank and renders message when provided', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AuthErrorBanner(message: null)),
        ),
      );
      expect(find.byKey(const ValueKey('auth_error_banner')), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AuthErrorBanner(message: 'Invalid credentials')),
        ),
      );
      expect(find.byKey(const ValueKey('auth_error_banner')), findsOneWidget);
      expect(find.text('Invalid credentials'), findsOneWidget);
    });

    testWidgets('LoginScreen displays error banner and disables button when submitting', (
      WidgetTester tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(authErrorMessageProvider.notifier)
          .setError('Invalid email or password.');
      container.read(authSubmittingProvider.notifier).setSubmitting(true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('Invalid email or password.'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.byKey(const ValueKey('login_submit_button')),
      );
      expect(button.onPressed, isNull);
    });
  });
}
