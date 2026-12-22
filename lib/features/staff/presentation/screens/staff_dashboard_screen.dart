import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../orders/domain/entities/order_status.dart';
import '../providers/staff_providers.dart';

class StaffDashboardScreen extends ConsumerWidget {
  const StaffDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(incomingOrdersProvider);
    final statusUpdate = ref.watch(staffOrderStatusUpdateProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Scan Pickup QR',
            onPressed: () => context.go(AppRoutes.qrScanner),
            icon: const Icon(Icons.qr_code_scanner),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not load incoming orders.\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (orderList) {
          final activeOrders =
              orderList.where((order) => order.status.isActive).toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: theme.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.receipt_long,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${activeOrders.length} incoming order${activeOrders.length == 1 ? '' : 's'}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (statusUpdate.hasError)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    color: theme.colorScheme.errorContainer,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('The status update could not be saved.'),
                    ),
                  ),
                ),
              if (activeOrders.isEmpty)
                const _EmptyOrders()
              else
                for (final order in activeOrders) ...[
                  _StaffOrderCard(
                    order: order,
                    updating: statusUpdate.isLoading,
                    onStatusChanged: (status) async {
                      await ref
                          .read(staffOrderStatusUpdateProvider.notifier)
                          .updateStatus(order.id, status);
                    },
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 48),
            SizedBox(height: 8),
            Text('No incoming orders'),
          ],
        ),
      ),
    );
  }
}

class _StaffOrderCard extends StatelessWidget {
  const _StaffOrderCard({
    required this.order,
    required this.updating,
    required this.onStatusChanged,
  });

  final Order order;
  final bool updating;
  final ValueChanged<OrderStatus> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = order.status;
    final nextStatus = switch (status) {
      OrderStatus.pending => OrderStatus.accepted,
      OrderStatus.accepted => OrderStatus.preparing,
      OrderStatus.preparing => OrderStatus.ready,
      OrderStatus.ready => OrderStatus.completed,
      OrderStatus.completed || OrderStatus.cancelled => null,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.id,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(
                  label: Text(status.label),
                  avatar: const Icon(Icons.timelapse, size: 18),
                ),
              ],
            ),
            Text(order.customerName, style: theme.textTheme.bodyMedium),
            if (order.phoneNumber != null && order.phoneNumber!.isNotEmpty)
              Text(order.phoneNumber!, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            for (final item in order.items)
              Text('${item.menuItem.name} x${item.quantity}'),
            if (order.pickupNote != null && order.pickupNote!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Note: ${order.pickupNote}'),
            ],
            const SizedBox(height: 8),
            Text(
              'Placed: ${order.createdAt.toLocal()}',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              'Estimated wait: ${order.estimatedWaitMinutes} min',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (nextStatus != null)
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: updating
                          ? null
                          : () => onStatusChanged(nextStatus),
                      child: Text('Mark ${nextStatus.label}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: updating
                        ? null
                        : () => onStatusChanged(OrderStatus.cancelled),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
