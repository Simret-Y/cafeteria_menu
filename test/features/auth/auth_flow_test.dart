import 'package:cafeteria_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Auth screen interactive flows', () {
    testWidgets('LoginScreen toggles password visibility', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const CafeteriaApp());
      await tester.pumpAndSettle();

      expect(find.byTooltip('Show password'), findsOneWidget);

      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('LoginScreen role selector routes staff', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const CafeteriaApp());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_email_field')),
        'staff@cafeteria.local',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'password123',
      );
      await tester.tap(find.text('Staff'));
      await tester.pumpAndSettle();

      final submit = find.byKey(const ValueKey('login_submit_button'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Staff Dashboard'), findsWidgets);
    });

    testWidgets('LoginScreen role selector routes manager', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const CafeteriaApp());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_email_field')),
        'manager@cafeteria.local',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password_field')),
        'password123',
      );
      await tester.tap(find.text('Manager'));
      await tester.pumpAndSettle();

      final submit = find.byKey(const ValueKey('login_submit_button'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Manager Dashboard'), findsWidgets);
    });

    testWidgets('RegisterScreen validates short name and returns to Login', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const CafeteriaApp());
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
  });
}
