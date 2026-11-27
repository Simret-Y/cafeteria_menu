import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/order.dart';
import '../providers/order_provider.dart';

/// Displays the tracking status, estimated wait time and a prototype pickup
/// QR area for a customer's most-recent order.
///
/// For Milestone 1 this screen reads from the [latestOrderProvider] which
/// returns the top entry from the in-memory order list.
class OrderTrackingScreen extends ConsumerWidget {
  /// Optional explicit order ID.  When provided the screen fetches that
  /// specific order; otherwise it falls back to the latest order.
  final String? orderId;

  const OrderTrackingScreen({super.key, this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allOrdersAsync = ref.watch(orderProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        title: const Text(
          'Order Tracking',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: allOrdersAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: Color(0xFFF97316)),
        ),
        error: (e, _) => Center(
          child: Text('Error: $e', style: const TextStyle(color: Colors.red)),
        ),
        data: (orders) {
          final Order? order = orderId != null
              ? orders.where((o) => o.id == orderId).firstOrNull
              : orders.firstOrNull;

          if (order == null) {
            return _NoOrderView();
          }
          return _OrderTrackingBody(order: order);
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty-state view
// ─────────────────────────────────────────────────────────────────────────────

class _NoOrderView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined,
              size: 80, color: Colors.white.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(
            'No active order found',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Place an order to start tracking it here.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main body
// ─────────────────────────────────────────────────────────────────────────────

class _OrderTrackingBody extends ConsumerWidget {
  final Order order;

  const _OrderTrackingBody({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OrderHeader(order: order),
          const SizedBox(height: 24),
          _StatusStepper(order: order),
          const SizedBox(height: 24),
          if (order.status != OrderStatus.pickedUp &&
              order.status != OrderStatus.cancelled)
            _WaitTimeCard(minutes: order.estimatedWaitMinutes),
          const SizedBox(height: 24),
          _OrderSummaryCard(order: order),
          const SizedBox(height: 24),
          _QrPlaceholderCard(order: order),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Order header
// ─────────────────────────────────────────────────────────────────────────────

class _OrderHeader extends StatelessWidget {
  final Order order;
  const _OrderHeader({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF97316), Color(0xFFEA580C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF97316).withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order ${order.id}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'For ${order.customerName}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          _StatusBadge(status: order.status),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Status badge
// ─────────────────────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final OrderStatus status;
  const _StatusBadge({required this.status});

  Color get _badgeColor {
    switch (status) {
      case OrderStatus.placed:
        return const Color(0xFF3B82F6);
      case OrderStatus.preparing:
        return const Color(0xFFF59E0B);
      case OrderStatus.ready:
        return const Color(0xFF22C55E);
      case OrderStatus.pickedUp:
        return const Color(0xFF6B7280);
      case OrderStatus.cancelled:
        return const Color(0xFFEF4444);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _badgeColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Status stepper
// ─────────────────────────────────────────────────────────────────────────────

class _StatusStepper extends StatelessWidget {
  final Order order;
  const _StatusStepper({required this.order});

  static const _steps = [
    (icon: Icons.receipt_long, label: 'Placed'),
    (icon: Icons.restaurant, label: 'Preparing'),
    (icon: Icons.check_circle_outline, label: 'Ready'),
    (icon: Icons.shopping_bag_outlined, label: 'Picked Up'),
  ];

  @override
  Widget build(BuildContext context) {
    final currentStep = order.status.stepIndex;

    if (order.status == OrderStatus.cancelled) {
      return _CancelledBanner();
    }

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
            'Order Progress',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: List.generate(_steps.length * 2 - 1, (i) {
              if (i.isOdd) {
                // Connector line
                final stepIndex = i ~/ 2;
                final isCompleted = currentStep > stepIndex;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    height: 3,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? const Color(0xFFF97316)
                          : const Color(0xFF334155),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }
              // Step circle
              final stepIndex = i ~/ 2;
              final isCompleted = currentStep >= stepIndex;
              final isCurrent = currentStep == stepIndex;
              final step = _steps[stepIndex];
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted
                      ? const Color(0xFFF97316)
                      : const Color(0xFF334155),
                  border: isCurrent
                      ? Border.all(color: Colors.white, width: 2)
                      : null,
                  boxShadow: isCurrent
                      ? [
                          BoxShadow(
                            color: const Color(0xFFF97316).withValues(alpha: 0.5),
                            blurRadius: 12,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  step.icon,
                  size: 20,
                  color: isCompleted ? Colors.white : const Color(0xFF64748B),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _steps
                .map(
                  (s) => Text(
                    s.label,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 11,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _CancelledBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF7F1D1D),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: const [
          Icon(Icons.cancel_outlined, color: Color(0xFFFCA5A5)),
          SizedBox(width: 12),
          Text(
            'This order has been cancelled.',
            style: TextStyle(color: Color(0xFFFCA5A5), fontSize: 15),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Estimated wait card
// ─────────────────────────────────────────────────────────────────────────────

class _WaitTimeCard extends StatelessWidget {
  final int minutes;
  const _WaitTimeCard({required this.minutes});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF97316).withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: Color(0xFFF97316), size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Estimated Wait Time',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  minutes == 0
                      ? 'Your order is ready!'
                      : '$minutes ${minutes == 1 ? 'minute' : 'minutes'}',
                  style: TextStyle(
                    color: minutes == 0
                        ? const Color(0xFF22C55E)
                        : Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Order summary card
// ─────────────────────────────────────────────────────────────────────────────

class _OrderSummaryCard extends StatelessWidget {
  final Order order;
  const _OrderSummaryCard({required this.order});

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
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF97316).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${item.quantity}×',
                      style: const TextStyle(
                        color: Color(0xFFF97316),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.menuItem.name,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),
                  Text(
                    'ETB ${item.subtotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(color: Color(0xFF334155), height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'ETB ${order.totalPrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFFF97316),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// QR placeholder card
// ─────────────────────────────────────────────────────────────────────────────

class _QrPlaceholderCard extends StatelessWidget {
  final Order order;
  const _QrPlaceholderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final isReady = order.status == OrderStatus.ready;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isReady
              ? const Color(0xFF22C55E).withValues(alpha: 0.5)
              : const Color(0xFF334155),
        ),
      ),
      child: Column(
        children: [
          Text(
            isReady ? 'Show this QR code at pickup' : 'Pickup QR Code',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          Opacity(
            opacity: isReady ? 1.0 : 0.3,
            child: _QrPatternWidget(orderId: order.id),
          ),
          const SizedBox(height: 16),
          Text(
            isReady
                ? 'Scan at the counter to verify pickup'
                : 'QR code will activate when your order is ready',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws a simple visual QR-code-like pattern using [CustomPaint].
/// No real QR scanning or generation — purely a visual prototype placeholder.
class _QrPatternWidget extends StatelessWidget {
  final String orderId;
  const _QrPatternWidget({required this.orderId});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(160, 160),
      painter: _QrPatternPainter(),
    );
  }
}

class _QrPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final cellSize = size.width / 10;

    // Outer position squares (top-left, top-right, bottom-left).
    void drawPositionMarker(double x, double y) {
      // Outer ring
      canvas.drawRect(
        Rect.fromLTWH(x, y, cellSize * 3, cellSize * 3),
        paint,
      );
      // Inner fill (gap created by background rect)
      canvas.drawRect(
        Rect.fromLTWH(
            x + cellSize * 0.7, y + cellSize * 0.7, cellSize * 1.6, cellSize * 1.6),
        Paint()..color = const Color(0xFF1E293B),
      );
      canvas.drawRect(
        Rect.fromLTWH(
            x + cellSize, y + cellSize, cellSize, cellSize),
        paint,
      );
    }

    drawPositionMarker(0, 0);
    drawPositionMarker(size.width - cellSize * 3, 0);
    drawPositionMarker(0, size.height - cellSize * 3);

    // Random-looking data modules.
    final pattern = [
      [4, 0], [5, 0], [6, 0], [4, 1], [6, 1],
      [4, 2], [5, 2], [6, 2], [7, 2], [8, 2],
      [3, 3], [5, 3], [7, 3], [3, 4], [4, 4],
      [6, 4], [8, 4], [9, 4], [3, 5], [5, 5],
      [7, 5], [9, 5], [4, 6], [5, 6], [8, 6],
      [3, 7], [6, 7], [9, 7], [4, 8], [5, 8],
      [7, 8], [8, 8], [3, 9], [5, 9], [7, 9], [9, 9],
    ];

    for (final cell in pattern) {
      canvas.drawRect(
        Rect.fromLTWH(
          cell[0] * cellSize,
          cell[1] * cellSize,
          cellSize * 0.9,
          cellSize * 0.9,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
