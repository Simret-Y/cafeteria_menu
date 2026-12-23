import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../cart/domain/entities/checkout_order.dart';
import '../../../orders/domain/entities/order_status.dart';
import '../../../orders/domain/repositories/order_repository.dart';
import '../../../orders/presentation/providers/order_providers.dart';

class StaffDashboardScreen extends ConsumerStatefulWidget {
  const StaffDashboardScreen({super.key});

  @override
  ConsumerState<StaffDashboardScreen> createState() =>
      _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends ConsumerState<StaffDashboardScreen> {
  String? _updatingOrderId;

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(orderProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh orders',
            onPressed: orders.isLoading
                ? null
                : () => ref.read(orderProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildError(context, error),
        data: (items) => items.isEmpty
            ? _buildEmpty(theme)
            : _buildOrderList(context, items, theme),
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    final message = error is OrderManagementException
        ? error.message
        : 'Could not load orders. Please try again.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => ref.read(orderProvider.notifier).refresh(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 72,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text('No orders yet', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'New customer orders will appear here.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderList(
    BuildContext context,
    List<CheckoutOrder> orders,
    ThemeData theme,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final order = orders[index];
        return _OrderCard(
          order: order,
          isUpdating: _updatingOrderId == order.orderId,
          onStatusChange: (newStatus) => _updateStatus(order, newStatus),
        );
      },
    );
  }

  Future<void> _updateStatus(CheckoutOrder order, OrderStatus status) async {
    setState(() => _updatingOrderId = order.orderId);
    try {
      await ref
          .read(orderProvider.notifier)
          .updateStatus(order.orderId, status);
    } on OrderManagementException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _updatingOrderId = null);
    }
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.isUpdating,
    required this.onStatusChange,
  });

  final CheckoutOrder order;
  final bool isUpdating;
  final Future<void> Function(OrderStatus) onStatusChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = OrderStatus.fromApi(order.status);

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
                    order.orderId,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _StatusChip(status: status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              order.customerName ?? 'Customer',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  '~${order.estimatedWaitMinutes} min',
                  style: theme.textTheme.bodySmall,
                ),
                const Spacer(),
                Text(
                  'ETB ${order.totalPrice.toStringAsFixed(0)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (status.isActive) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              _buildActions(context, status),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, OrderStatus status) {
    final next = _nextStatus(status);
    if (next == null) return const SizedBox.shrink();

    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            key: ValueKey('action_${next.name}'),
            onPressed: isUpdating ? null : () => onStatusChange(next),
            icon: isUpdating
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(_iconFor(next), size: 18),
            label: Text('Mark as ${next.label}'),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: isUpdating
              ? null
              : () => onStatusChange(OrderStatus.cancelled),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  OrderStatus? _nextStatus(OrderStatus current) {
    switch (current) {
      case OrderStatus.pending:
      case OrderStatus.accepted:
      case OrderStatus.placed:
        return OrderStatus.preparing;
      case OrderStatus.preparing:
        return OrderStatus.ready;
      case OrderStatus.ready:
        return OrderStatus.completed;
      case OrderStatus.completed:
      case OrderStatus.cancelled:
        return null;
    }
  }

  IconData _iconFor(OrderStatus status) {
    switch (status) {
      case OrderStatus.preparing:
        return Icons.kitchen;
      case OrderStatus.ready:
        return Icons.check_circle_outline;
      case OrderStatus.completed:
        return Icons.done_all;
      case OrderStatus.pending:
      case OrderStatus.accepted:
      case OrderStatus.placed:
      case OrderStatus.cancelled:
        return Icons.arrow_forward;
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final OrderStatus status;

  Color _color(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (status) {
      case OrderStatus.pending:
      case OrderStatus.accepted:
      case OrderStatus.placed:
        return cs.primary;
      case OrderStatus.preparing:
        return Colors.orange;
      case OrderStatus.ready:
        return Colors.green;
      case OrderStatus.completed:
        return cs.onSurfaceVariant;
      case OrderStatus.cancelled:
        return cs.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
