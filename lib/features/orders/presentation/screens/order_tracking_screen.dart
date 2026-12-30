import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../menu/presentation/widgets/meal_visual.dart';
import '../providers/order_providers.dart';

class OrderTrackingScreen extends ConsumerWidget {
  const OrderTrackingScreen({super.key, this.orderId});

  final String? orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    if (orderId == null || orderId!.trim().isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Tracking')),
        bottomNavigationBar: const AppBottomNav(),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No order ID was provided. Place an order to track it.',
            ),
          ),
        ),
      );
    }

    final orderAsync = ref.watch(orderByIdProvider(orderId!));
    return Scaffold(
      appBar: AppBar(title: const Text('Order Tracking')),
      bottomNavigationBar: const AppBottomNav(),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Semantics(
              liveRegion: true,
              child: Text(
                'Unable to load this order. Please try again.',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ),
        ),
        data: (order) {
          if (order == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('This order could not be found.'),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order ${order.id}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Chip(
                          label: Text(order.status.label.toUpperCase()),
                          backgroundColor: theme.colorScheme.primaryContainer,
                        ),
                        const SizedBox(height: 16),
                        if (order.pickupToken != null &&
                            order.pickupToken!.trim().isNotEmpty)
                          Text('Pickup token: ${order.pickupToken!}'),
                        const SizedBox(height: 8),
                        Text(
                          'Estimated wait: ~${order.estimatedWaitMinutes} minutes',
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Order Items',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final item in order.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.menuItem.name} x${item.quantity}',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(MealVisual.formatPrice(item.lineTotal)),
                              ],
                            ),
                          ),
                        const Divider(height: 24),
                        _DetailRow(
                          label: 'Total',
                          value: MealVisual.formatPrice(order.totalPrice),
                        ),
                        _DetailRow(
                          label: 'Placed',
                          value: _formatTimestamp(order.createdAt.toLocal()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

String _formatTimestamp(DateTime dateTime) {
  final year = dateTime.year.toString().padLeft(4, '0');
  final month = dateTime.month.toString().padLeft(2, '0');
  final day = dateTime.day.toString().padLeft(2, '0');
  final hour = dateTime.hour.toString().padLeft(2, '0');
  final minute = dateTime.minute.toString().padLeft(2, '0');
  return '$year-$month-$day $hour:$minute';
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label)),
          const SizedBox(width: 8),
          Flexible(child: Text(value, textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}
