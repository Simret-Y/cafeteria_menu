import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../cart/domain/entities/checkout_order.dart';
import '../../../cart/presentation/providers/cart_providers.dart'
    show apiOrderRepositoryProvider;
import '../../domain/entities/order_status.dart';
import '../../domain/repositories/order_repository.dart';

final orderManagementRepositoryProvider = Provider<OrderManagementRepository>(
  (ref) => ref.watch(apiOrderRepositoryProvider),
);

class OrderNotifier extends AsyncNotifier<List<CheckoutOrder>> {
  OrderManagementRepository get _repository =>
      ref.read(orderManagementRepositoryProvider);

  @override
  Future<List<CheckoutOrder>> build() => _repository.getOrders();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_repository.getOrders);
  }

  Future<CheckoutOrder> getOrderById(String id) async {
    final order = await _repository.getOrderById(id);
    _replaceOrAdd(order);
    return order;
  }

  Future<CheckoutOrder> updateStatus(String orderId, OrderStatus status) async {
    final updatedOrder = await _repository.updateStatus(orderId, status);
    _replaceOrAdd(updatedOrder);
    return updatedOrder;
  }

  void _replaceOrAdd(CheckoutOrder order) {
    final currentOrders = state.asData?.value ?? const <CheckoutOrder>[];
    final index = currentOrders.indexWhere(
      (existing) => existing.orderId == order.orderId,
    );
    if (index < 0) {
      state = AsyncData([order, ...currentOrders]);
      return;
    }

    final updatedOrders = [...currentOrders];
    updatedOrders[index] = order;
    state = AsyncData(updatedOrders);
  }
}

final orderProvider = AsyncNotifierProvider<OrderNotifier, List<CheckoutOrder>>(
  OrderNotifier.new,
);

final latestOrderProvider = Provider<AsyncValue<CheckoutOrder?>>((ref) {
  return ref
      .watch(orderProvider)
      .whenData((orders) => orders.isEmpty ? null : orders.first);
});

final activeOrdersProvider = Provider<AsyncValue<List<CheckoutOrder>>>((ref) {
  return ref
      .watch(orderProvider)
      .whenData(
        (orders) => orders
            .where((order) => OrderStatus.fromApi(order.status).isActive)
            .toList(),
      );
});
