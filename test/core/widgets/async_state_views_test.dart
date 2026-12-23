import 'package:cafeteria_app/core/widgets/async_state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AppLoadingView shows progress indicator and message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppLoadingView(message: 'Loading menu...')),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading menu...'), findsOneWidget);
  });

  testWidgets('AppErrorView shows message and triggers retry callback', (
    WidgetTester tester,
  ) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppErrorView(
            title: 'Menu unavailable',
            message: 'Unable to reach server',
            onRetry: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.text('Menu unavailable'), findsOneWidget);
    expect(find.text('Unable to reach server'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();

    expect(retried, isTrue);
  });

  testWidgets('AppEmptyView shows title, message, and triggers action', (
    WidgetTester tester,
  ) async {
    var acted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppEmptyView(
            title: 'No items',
            message: 'Try again later',
            actionLabel: 'Refresh',
            onAction: () => acted = true,
          ),
        ),
      ),
    );

    expect(find.text('No items'), findsOneWidget);
    expect(find.text('Try again later'), findsOneWidget);

    await tester.tap(find.text('Refresh'));
    await tester.pump();

    expect(acted, isTrue);
  });
}
