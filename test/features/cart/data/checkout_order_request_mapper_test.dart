import 'package:cafeteria_app/features/cart/data/mappers/checkout_order_request_mapper.dart';
import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/cart/domain/entities/checkout_order.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:flutter_test/flutter_test.dart';

const _burger = MenuItem(
  id: 'burger_01',
  name: 'Chicken Burger',
  description: 'Fresh chicken burger',
  price: 250.0,
  imageUrl: '',
  category: 'Fast Food',
  isAvailable: true,
  prepTimeMinutes: 15,
);

void main() {
  group('CheckoutOrderRequestMapper', () {
    test('maps cart items and all payment method names cleanly', () {
      for (final method in PaymentMethod.values) {
        final dto = CheckoutOrderRequestMapper.toRequestDto(
          items: const [CartItem(menuItem: _burger, quantity: 2)],
          customerName: ' Meresiet ',
          phoneNumber: '0911223344',
          pickupNote: 'No onions',
          paymentMethod: method,
        );

        expect(dto.toJson(), {
          'items': [
            {'menuItemId': 'burger_01', 'quantity': 2},
          ],
          'customerName': 'Meresiet',
          'phoneNumber': '0911223344',
          'pickupNote': 'No onions',
          'paymentMethod': method.name,
        });
      }
    });

    test('omits blank optional fields', () {
      final dto = CheckoutOrderRequestMapper.toRequestDto(
        items: const [CartItem(menuItem: _burger, quantity: 1)],
        pickupNote: '   ',
      );

      expect(dto.toJson(), {
        'items': [
          {'menuItemId': 'burger_01', 'quantity': 1},
        ],
      });
    });

    test('throws StateError when cart has no positive-quantity items', () {
      expect(
        () => CheckoutOrderRequestMapper.toRequestDto(items: const []),
        throwsStateError,
      );
      expect(
        () => CheckoutOrderRequestMapper.toRequestDto(
          items: const [CartItem(menuItem: _burger, quantity: 0)],
        ),
        throwsStateError,
      );
    });
  });
}
