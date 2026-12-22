import 'package:cafeteria_app/features/menu/presentation/widgets/meal_visual.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MealVisual falls back to default icon for null or empty URL', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              MealVisual(imageKey: null),
              MealVisual(imageKey: '   '),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.restaurant_menu), findsNWidgets(2));
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('MealVisual preserves legacy icon key mapping', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MealVisual(imageKey: 'sandwich')),
      ),
    );

    expect(find.byIcon(Icons.lunch_dining), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
