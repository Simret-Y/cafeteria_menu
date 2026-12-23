import 'package:cafeteria_app/features/orders/domain/entities/order_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps API and legacy order statuses explicitly', () {
    expect(OrderStatus.fromApi('pending'), OrderStatus.pending);
    expect(OrderStatus.fromApi('accepted'), OrderStatus.accepted);
    expect(OrderStatus.fromApi('placed'), OrderStatus.pending);
    expect(OrderStatus.fromApi('pickedup'), OrderStatus.completed);
    expect(OrderStatus.placed.apiValue, 'pending');
  });

  test('rejects unknown API statuses instead of displaying a false status', () {
    expect(
      () => OrderStatus.fromApi('in_progress'),
      throwsA(isA<FormatException>()),
    );
  });
}
