import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/placeholder_screen.dart';
import '../../../cart/presentation/providers/cart_providers.dart';
import '../../../menu/presentation/widgets/meal_visual.dart';
import '../providers/order_providers.dart';
import '../../domain/entities/order_status.dart';

/// Placeholder order tracking screen.
///
/// Owned by Meresiet (customer-facing UI). Replace with the real
/// Order Tracking screen when ready — keep the file path and class name.
class OrderTrackingScreen extends ConsumerWidget {
  const OrderTrackingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(
      cartProvider.select((state) => state.lastPlacedOrder),
    );
    if (order == null) {
      return const Scaffold(
        bottomNavigationBar: AppBottomNav(),
        body: PlaceholderScreen(
          title: 'Order Tracking',
          icon: Icons.track_changes,
          owner: 'Meresiet',
        ),
      );
    }

    final liveOrder = ref.watch(firestoreOrderByIdProvider(order.orderId));
    final currentStatus = liveOrder.value?.status.label ?? order.status;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Order Tracking')),
      bottomNavigationBar: const AppBottomNav(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order ${order.orderId}',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    avatar: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: Text(currentStatus.toUpperCase()),
                  ),
                  const SizedBox(height: 8),
                  Text('Pickup token: ${order.pickupToken}'),
                  Text(
                    'Estimated wait: ~${order.estimatedWaitMinutes} minutes',
                  ),
                  Text('Placed: ${order.createdAt.toLocal()}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Order Items', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final item in order.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${item.name} x${item.quantity}'),
                          ),
                          Text(MealVisual.formatPrice(item.subtotal)),
                        ],
                      ),
                    ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total', style: theme.textTheme.titleMedium),
                      Text(
                        MealVisual.formatPrice(order.totalPrice),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
