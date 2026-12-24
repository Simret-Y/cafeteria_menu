import 'package:flutter_test/flutter_test.dart';

import 'package:cafeteria_app/main.dart';

void main() {
  testWidgets('App launches and shows Firebase login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CafeteriaApp());
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsWidgets);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text("Don't have an account? Register"), findsOneWidget);
  });

  testWidgets('Login navigates to register', (WidgetTester tester) async {
    await tester.pumpWidget(const CafeteriaApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();

    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('Login screen has no role selector', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CafeteriaApp());
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Customer'), findsNothing);
    expect(find.text('Staff'), findsNothing);
    expect(find.text('Manager'), findsNothing);
  });

  testWidgets('Registration is customer-only', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CafeteriaApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Staff'), findsNothing);
    expect(find.text('Manager'), findsNothing);
  });
}
