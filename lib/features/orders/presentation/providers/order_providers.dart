
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/firestore_order_repository.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';

/// Shared repository for creating, reading, and updating customer orders.
///
/// Tests can override this provider with an in-memory fake repository.
final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => FirestoreOrderRepository(),
);

/// Watches one order by its Firestore document ID.
final orderByIdProvider = StreamProvider.family<Order?, String>((ref, orderId) {
  return ref.watch(orderRepositoryProvider).watchOrder(orderId);
});
