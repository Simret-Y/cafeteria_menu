import 'package:cloud_firestore/cloud_firestore.dart';

import '../features/menu/data/sample_menu_data.dart';
import '../features/orders/data/sample_order_data.dart';

Future<void> seedFirestore() async {
  final firestore = FirebaseFirestore.instance;

  for (final item in sampleMenuItems) {
    final ref = firestore.collection('menuItems').doc(item.id);
    if (!(await ref.get()).exists) {
      await ref.set(item.toFirestore());
    }
  }

  for (final order in sampleOrders) {
    final ref = firestore.collection('orders').doc(order.id);
    if (!(await ref.get()).exists) {
      await ref.set({
        'customerName': order.customerName,
        'items': order.items.map((item) => item.toMap()).toList(),
        'status': order.status.name,
        'createdAt': Timestamp.fromDate(order.createdAt),
        'estimatedWaitMinutes': order.estimatedWaitMinutes,
      });
    }
  }
}
