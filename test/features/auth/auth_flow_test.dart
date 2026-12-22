import 'package:cafeteria_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Auth screen interactive flows', () {
    testWidgets('LoginScreen toggles password visibility', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byTooltip('Show password'), findsOneWidget);

      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('LoginScreen routes staff based on resolved Firestore role', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          authNotifierFactory: () => FakeAuthNotifier(
            signInRole: UserRole.staff,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_email_field')),
        'staff@cafeteria.local',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'password123',
      );

      final submit = find.byKey(const ValueKey('login_submit_button'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Staff Dashboard'), findsWidgets);
    });

    testWidgets('LoginScreen routes manager based on resolved Firestore role', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          authNotifierFactory: () => FakeAuthNotifier(
            signInRole: UserRole.manager,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_email_field')),
        'manager@cafeteria.local',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'password123',
      );

      final submit = find.byKey(const ValueKey('login_submit_button'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Manager Dashboard'), findsWidgets);
    });

    testWidgets('LoginScreen displays AuthErrorBanner on sign-in failure', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          authNotifierFactory: () => FakeAuthNotifier(
            signInError: const AuthFailure(
              'Invalid email or password. Please try again.',
              code: 'invalid-credential',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_email_field')),
        'wrong@cafeteria.local',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'wrongpass',
      );

      final submit = find.byKey(const ValueKey('login_submit_button'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('auth_error_banner')),
        findsOneWidget,
      );
      expect(
        find.text('Invalid email or password. Please try again.'),
        findsOneWidget,
      );
    });

    testWidgets('RegisterScreen validates short name and returns to Login', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text("Don't have an account? Register"));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('register_name_field')),
        'A',
      );
      final submit = find.byKey(const ValueKey('register_submit_button'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Name must be at least 2 characters'), findsOneWidget);

      final backButton = find.text('Back to Login');
      await tester.ensureVisible(backButton);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      expect(find.text('Cafeteria App'), findsOneWidget);
    });

    testWidgets('Customer Sign Out invokes signOutFirebase and returns to Login', (
      WidgetTester tester,
    ) async {
      final fakeAuth = FakeAuthNotifier();
      await tester.pumpWidget(
        buildTestApp(authNotifierFactory: () => fakeAuth),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue as Customer'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Sign Out'));
      await tester.pumpAndSettle();

      expect(fakeAuth.signOutCalls, 1);
      expect(find.text('Cafeteria App'), findsOneWidget);
    });
  });
}
