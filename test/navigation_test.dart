import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_auth.dart';

Future<void> _signInAs(WidgetTester tester, String role) async {
  await tester.pumpWidget(fakeAuthApp(role: role));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const ValueKey('login_email_field')),
    'user@cafeteria.local',
  );
  await tester.enterText(
    find.byKey(const ValueKey('login_password_field')),
    'password123',
  );
  await tester.tap(find.byKey(const ValueKey('login_submit_button')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('App launches with Firebase login rather than demo role access', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(fakeAuthApp());
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsWidgets);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Continue as Customer'), findsNothing);
    expect(find.text('Continue as Staff'), findsNothing);
    expect(find.text('Continue as Manager'), findsNothing);
  });

  testWidgets('Login navigates to registration', (WidgetTester tester) async {
    await tester.pumpWidget(fakeAuthApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();

    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('Customer login opens customer navigation', (
    WidgetTester tester,
  ) async {
    await _signInAs(tester, 'customer');

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
  });

  testWidgets('Staff role is resolved from the user profile', (
    WidgetTester tester,
  ) async {
    await _signInAs(tester, 'staff');

    expect(find.text('Staff Dashboard'), findsWidgets);
    expect(find.text('QR Scanner'), findsOneWidget);
    expect(find.text('Cart'), findsNothing);
  });

  testWidgets('Manager role is resolved from the user profile', (
    WidgetTester tester,
  ) async {
    await _signInAs(tester, 'manager');

    expect(find.text('Manager Dashboard'), findsWidgets);
    expect(find.text('Cart'), findsNothing);
  });

  testWidgets('Customer navigation switches between app sections', (
    WidgetTester tester,
  ) async {
    await _signInAs(tester, 'customer');

    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Cart'), findsWidgets);

    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('Order Tracking'), findsWidgets);
  });

  testWidgets('Staff navigation opens the QR scanner', (
    WidgetTester tester,
  ) async {
    await _signInAs(tester, 'staff');

    await tester.tap(find.text('QR Scanner'));
    await tester.pumpAndSettle();
    expect(find.text('QR Scanner'), findsWidgets);
  });

  testWidgets('Customer route navigation does not raise widget errors', (
    WidgetTester tester,
  ) async {
    await _signInAs(tester, 'customer');

    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
