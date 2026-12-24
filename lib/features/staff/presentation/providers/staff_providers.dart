import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../orders/data/repositories/firestore_order_repository.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../orders/domain/entities/order_status.dart';
import '../../../orders/domain/repositories/order_repository.dart';

final staffOrderRepositoryProvider = Provider<OrderRepository>(
  (ref) => FirestoreOrderRepository(),
);

final incomingOrdersProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(staffOrderRepositoryProvider).watchAllOrders();
});

class StaffOrderStatusNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> updateStatus(String orderId, OrderStatus status) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(staffOrderRepositoryProvider)
          .updateStatus(orderId, status);
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    }
  }
}

final staffOrderStatusUpdateProvider =
    AsyncNotifierProvider<StaffOrderStatusNotifier, void>(
      StaffOrderStatusNotifier.new,
    );
