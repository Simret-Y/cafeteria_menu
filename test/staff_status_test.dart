import 'package:cafeteria_app/features/orders/domain/entities/order_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderStatus', () {
    test('supports the Staff preparation lifecycle', () {
      expect(OrderStatus.pending.label, 'Pending');
      expect(OrderStatus.accepted.label, 'Accepted');
      expect(OrderStatus.preparing.label, 'Preparing');
      expect(OrderStatus.ready.label, 'Ready for Pickup');
      expect(OrderStatus.completed.label, 'Completed');
    });

    test('completed and cancelled are terminal states', () {
      expect(OrderStatus.completed.isActive, isFalse);
      expect(OrderStatus.cancelled.isActive, isFalse);
    });

    test('maps API aliases and unknown values safely', () {
      expect(OrderStatus.fromApi('placed'), OrderStatus.pending);
      expect(OrderStatus.fromApi('pickedup'), OrderStatus.completed);
      expect(OrderStatus.fromApi('ready'), OrderStatus.ready);
      expect(OrderStatus.fromApi('unknown'), OrderStatus.pending);
      expect(OrderStatus.fromApi(null), OrderStatus.pending);
    });
  });
}
