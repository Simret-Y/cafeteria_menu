
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../cart/domain/entities/cart_item.dart';
import '../../../cart/domain/entities/checkout_order.dart';
import '../../../cart/domain/entities/order_line_item.dart';
import '../../../cart/presentation/providers/cart_providers.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../providers/order_providers.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  const OrderTrackingScreen({super.key});

  @override
  ConsumerState<OrderTrackingScreen> createState() =>
      _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lastOrder = ref.read(cartProvider).lastPlacedOrder;
      if (lastOrder != null) {
        ref.read(orderProvider.notifier).trackFromCheckout(lastOrder);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final trackedOrder = ref.watch(latestOrderProvider);
    final checkoutOrder = ref.watch(cartProvider).lastPlacedOrder;

    if (trackedOrder == null && checkoutOrder == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Tracking')),
        bottomNavigationBar: const AppBottomNav(),
        body: const Center(
          child: Text(
            'No active order.\nPlace an order from the menu to track it here.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final status = trackedOrder?.status ?? OrderStatus.placed;
    final orderId = trackedOrder?.id ?? checkoutOrder?.orderId ?? '';
    final customerName =
        trackedOrder?.customerName ??
        checkoutOrder?.customerName ??
        '';
    final totalPrice =
        trackedOrder?.totalPrice ??
        checkoutOrder?.totalPrice ??
        0.0;
    final waitMinutes =
        trackedOrder?.estimatedWaitMinutes ??
        checkoutOrder?.estimatedWaitMinutes ??
        10;

    final List<dynamic> items = trackedOrder != null
        ? trackedOrder.items
        : checkoutOrder?.items ?? <dynamic>[];

    final pickupToken = checkoutOrder?.pickupToken;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          'Order Tracking',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      bottomNavigationBar: const AppBottomNav(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _OrderHeader(
            orderId: orderId,
            customerName: customerName,
          ),
          if (pickupToken != null) ...[
            const SizedBox(height: 16),
            _InfoCard(
              title: 'Pickup Token',
              value: pickupToken,
              icon: Icons.confirmation_number_outlined,
            ),
          ],
          const SizedBox(height: 20),
          if (status == OrderStatus.cancelled)
            const _CancelledBanner()
          else
            _StatusStepper(currentStatus: status),
          const SizedBox(height: 20),
          _WaitTimeCard(
            minutes: waitMinutes,
            status: status,
          ),
          const SizedBox(height: 20),
          _OrderSummaryCard(
            items: items,
            totalPrice: totalPrice,
          ),
          const SizedBox(height: 20),
          _QrPlaceholderCard(
            orderId: orderId,
            isReady: status == OrderStatus.ready,
          ),
        ],
      ),
    );
  }
}

class _OrderHeader extends StatelessWidget {
  const _OrderHeader({
    required this.orderId,
    required this.customerName,
  });

  final String orderId;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.receipt_long,
            color: Colors.white,
            size: 28,
          ),
          const SizedBox(height: 12),
          Text(
            'Order $orderId',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'For $customerName',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF22C55E), size: 28),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pickup Token',
                style: TextStyle(color: Colors.white70),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusStepper extends StatelessWidget {
  const _StatusStepper({required this.currentStatus});

  final OrderStatus currentStatus;

  static const steps = [
    OrderStatus.placed,
    OrderStatus.preparing,
    OrderStatus.ready,
    OrderStatus.completed,
  ];

  @override
  Widget build(BuildContext context) {
    final currentStep = currentStatus.stepIndex;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Status',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 20),
          for (int i = 0; i < steps.length; i++) ...[
            Row(
              children: [
                Icon(
                  i < currentStep
                      ? Icons.check_circle
                      : i == currentStep
                          ? Icons.radio_button_checked
                          : Icons.circle_outlined,
                  color: i <= currentStep
                      ? const Color(0xFF22C55E)
                      : Colors.white38,
                  size: 28,
                ),
                const SizedBox(width: 14),
                Text(
                  steps[i].label,
                  style: TextStyle(
                    color: i <= currentStep
                        ? Colors.white
                        : Colors.white38,
                    fontWeight: i == currentStep
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
            if (i < steps.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 13),
                child: Container(
                  height: 24,
                  width: 2,
                  color: i < currentStep
                      ? const Color(0xFF22C55E)
                      : Colors.white24,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _WaitTimeCard extends StatelessWidget {
  const _WaitTimeCard({
    required this.minutes,
    required this.status,
  });

  final int minutes;
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final done = !status.isActive;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.access_time,
            color: done ? Colors.green : Colors.orange,
            size: 36,
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                done ? 'Order Complete' : 'Estimated Wait Time',
                style: const TextStyle(color: Colors.white70),
              ),
              Text(
                done ? 'Thank you!' : '$minutes minutes',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.items,
    required this.totalPrice,
  });

  final List<dynamic> items;
  final double totalPrice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Summary',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 16),
          ...items.map((item) {
            late final String name;
            late final int quantity;
            late final double subtotal;

            if (item is CartItem) {
              name = item.menuItem.name;
              quantity = item.quantity;
              subtotal = item.lineTotal;
            } else if (item is OrderLineItem) {
              name = item.name;
              quantity = item.quantity;
              subtotal = item.subtotal;
            } else {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$name x$quantity',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                  Text(
                    'ETB ${subtotal.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            );
          }),
          const Divider(color: Colors.white24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'ETB ${totalPrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFF818CF8),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QrPlaceholderCard extends StatelessWidget {
  const _QrPlaceholderCard({
    required this.orderId,
    required this.isReady,
  });

  final String orderId;
  final bool isReady;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            Icons.qr_code_2,
            size: 70,
            color: isReady ? Colors.green : Colors.white38,
          ),
          const SizedBox(height: 10),
          Text(
            isReady
                ? 'Show QR to Staff'
                : 'QR Code available when ready',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (!isReady)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Your QR code will appear here when your order is ready.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
            ),
        ],
      ),
    );
  }
}

class _CancelledBanner extends StatelessWidget {
  const _CancelledBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.red.withValues(alpha: 0.4),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.cancel_outlined, color: Colors.red, size: 28),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Order Cancelled\nPlease contact the cafeteria for assistance.',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
