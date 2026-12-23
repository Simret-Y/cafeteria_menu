import 'package:cafeteria_app/features/auth/domain/app_user.dart';
import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order_status.dart';
import 'package:cafeteria_app/features/orders/domain/wait_time_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Tinsae data layer', () {
    test('AppUser serializes role and profile fields for Firestore', () {
      const user = AppUser(
        id: 'user-1',
        name: 'Tinsae Aysheshim',
        email: 'tinsae@example.com',
        role: 'manager',
      );

      final data = user.toFirestore();

      expect(data['name'], 'Tinsae Aysheshim');
      expect(data['email'], 'tinsae@example.com');
      expect(data['role'], 'manager');
      expect(data['updatedAt'], isA<DateTime>());
    });

    test('AppUser deserializes Firestore role fields safely', () {
      final user = AppUser.fromFirestore('user-2', {
        'name': 'Meresiet Zekiros',
        'email': 'meresiet@example.com',
      });

      expect(user.id, 'user-2');
      expect(user.role, 'customer');
    });

    test('OrderStatus accepts API and Milestone 1 values', () {
      expect(OrderStatus.fromApi('pending'), OrderStatus.pending);
      expect(OrderStatus.fromApi('accepted'), OrderStatus.accepted);
      expect(OrderStatus.fromApi('preparing'), OrderStatus.preparing);
      expect(OrderStatus.fromApi('ready'), OrderStatus.ready);
      expect(OrderStatus.fromApi('completed'), OrderStatus.completed);
      expect(OrderStatus.fromApi('placed'), OrderStatus.pending);
      expect(OrderStatus.fromApi('pickedup'), OrderStatus.completed);
      expect(OrderStatus.fromApi('unknown'), OrderStatus.pending);
    });

    test('WaitTimeCalculator combines preparation time and active queue', () {
      const calculator = WaitTimeCalculator();
      const items = [
        CartItem(
          menuItem: MenuItem(
            id: 'burger',
            name: 'Burger',
            description: 'Test',
            price: 250,
            category: 'Fast Food',
            isAvailable: true,
            prepTimeMinutes: 15,
          ),
          quantity: 2,
        ),
      ];

      expect(calculator.calculate(items, activeOrderUnits: 3), 36);
    });

    test('WaitTimeCalculator clamps minimum and maximum values', () {
      const calculator = WaitTimeCalculator();

      expect(calculator.calculate(const [], activeOrderUnits: 100), 0);
      expect(
        calculator.calculate(
          const [
            CartItem(
              menuItem: MenuItem(
                id: 'large',
                name: 'Large Meal',
                description: 'Test',
                price: 500,
                category: 'Meals',
                isAvailable: true,
                prepTimeMinutes: 60,
              ),
              quantity: 1,
            ),
          ],
        ),
        60,
      );
    });
  });
}
