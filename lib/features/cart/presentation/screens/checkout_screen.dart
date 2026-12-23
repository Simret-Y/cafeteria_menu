import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/validators/form_validators.dart';
import '../../../auth/presentation/providers/auth_form_providers.dart';
import '../../../menu/presentation/widgets/meal_visual.dart';
import '../../../orders/data/dtos/order_response_dto.dart';
import '../../../orders/presentation/providers/order_api_providers.dart';
import '../../../orders/presentation/providers/order_providers.dart'
    show firestoreOrderRepositoryProvider, orderProvider;
import '../../data/mappers/checkout_order_request_mapper.dart';
import '../../domain/entities/checkout_order.dart';
import '../../domain/entities/order_line_item.dart';
import '../providers/cart_providers.dart';

/// Checkout screen with customer pickup validation, payment selection, and
/// FastAPI order submission via [OrderApiService].
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _phoneController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final currentName = ref.read(customerDisplayNameProvider) ?? '';
    _nameController = TextEditingController(text: currentName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final isSubmitting = ref.watch(isSubmittingOrderProvider);
    final checkoutError = ref.watch(checkoutErrorProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: cart.items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 64,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No items to check out',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go(AppRoutes.home),
                      child: const Text('Back to Menu'),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (checkoutError != null && checkoutError.isNotEmpty) ...[
                      Container(
                        key: const ValueKey('checkout_error_banner'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 20,
                              color: theme.colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                checkoutError,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      'Pickup Details',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('checkout_name_field'),
                      controller: _nameController,
                      enabled: !isSubmitting,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Customer Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: FormValidators.fullName,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const ValueKey('checkout_phone_field'),
                      controller: _phoneController,
                      enabled: !isSubmitting,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: '0911223344',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: FormValidators.phone,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const ValueKey('checkout_note_field'),
                      controller: _noteController,
                      enabled: !isSubmitting,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Pickup Note (Optional)',
                        hintText: 'e.g., Extra napkins or mild spice',
                        prefixIcon: Icon(Icons.note_alt_outlined),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Payment Method',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RadioGroup<PaymentMethod>(
                      groupValue: cart.selectedPaymentMethod,
                      onChanged: (value) {
                        if (value != null && !isSubmitting) {
                          ref
                              .read(cartProvider.notifier)
                              .selectPaymentMethod(value);
                        }
                      },
                      child: Column(
                        children: [
                          for (final method in PaymentMethod.values)
                            RadioListTile<PaymentMethod>(
                              contentPadding: EdgeInsets.zero,
                              title: Text(method.label),
                              value: method,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order Summary',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final entry in cart.items)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${entry.menuItem.name} x${entry.quantity}',
                                      ),
                                    ),
                                    Text(
                                      MealVisual.formatPrice(entry.lineTotal),
                                    ),
                                  ],
                                ),
                              ),
                            const Divider(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Estimated Wait'),
                                Text('~${cart.estimatedWaitMinutes} minutes'),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Total',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  MealVisual.formatPrice(cart.totalPrice),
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
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const ValueKey('place_order_button'),
                      onPressed: isSubmitting ? null : _placeOrder,
                      child: isSubmitting
                          ? const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text('Placing Order...'),
                              ],
                            )
                          : const Text('Place Order'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _placeOrder() async {
    if (ref.read(isSubmittingOrderProvider)) return;

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final cart = ref.read(cartProvider);
    ref.read(checkoutErrorProvider.notifier).clear();
    ref.read(isSubmittingOrderProvider.notifier).setSubmitting(true);

    try {
      final requestDto = CheckoutOrderRequestMapper.toRequestDto(
        items: cart.items,
        customerName: _nameController.text,
        phoneNumber: _phoneController.text,
        pickupNote: _noteController.text,
        paymentMethod: cart.selectedPaymentMethod,
      );

      final orderNotifier = ref.read(orderProvider.notifier);
      final cartNotifier = ref.read(cartProvider.notifier);
      final firestoreOrderRepo = Firebase.apps.isEmpty
          ? null
          : ref.read(firestoreOrderRepositoryProvider);

      final order = await ref
          .read(orderApiServiceProvider)
          .createOrder(requestDto);

      // Save the confirmed API order and clear the cart ONLY after HTTP 201.
      final checkoutOrder = _toCheckoutOrder(order);
      orderNotifier.trackFromCheckout(checkoutOrder);
      await cartNotifier.recordPlacedOrderAndClearCart(checkoutOrder);
      if (firestoreOrderRepo != null) {
        try {
          await firestoreOrderRepo.saveCheckoutOrder(checkoutOrder);
        } catch (_) {
          if (mounted) {
            ref.read(checkoutErrorProvider.notifier).setError(
                  'Order was placed, but live tracking could not sync. '
                  'Check your connection or contact staff.',
                );
          }
        }
      }

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Order Placed'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Order ID: ${order.id}'),
              const SizedBox(height: 6),
              Text('Pickup Token: ${order.pickupToken}'),
              const SizedBox(height: 6),
              Text('Status: ${order.status}'),
              const SizedBox(height: 6),
              Text('Total: ${MealVisual.formatPrice(order.totalAmount)}'),
              const SizedBox(height: 6),
              Text('Estimated Wait: ~${order.estimatedWaitMinutes} minutes'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.go(AppRoutes.home);
              },
              child: const Text('Back to Home'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.go(AppRoutes.orderTracking);
              },
              child: const Text('Track Order'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      _handleCheckoutFailure(e.message);
    } on StateError catch (e) {
      _handleCheckoutFailure(e.message);
    } catch (_) {
      _handleCheckoutFailure(
        'Could not place your order right now. Your cart has been saved.',
      );
    } finally {
      if (mounted) {
        ref.read(isSubmittingOrderProvider.notifier).setSubmitting(false);
      }
    }
  }

  void _handleCheckoutFailure(String message) {
    if (!mounted) return;
    ref.read(checkoutErrorProvider.notifier).setError(message);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  CheckoutOrder _toCheckoutOrder(OrderResponseDto order) {
    PaymentMethod? parsedPaymentMethod;
    final rawPayment = order.paymentMethod;
    if (rawPayment != null && rawPayment.isNotEmpty) {
      for (final method in PaymentMethod.values) {
        if (method.name == rawPayment) {
          parsedPaymentMethod = method;
          break;
        }
      }
    }

    return CheckoutOrder(
      orderId: order.id,
      userId: order.userId,
      customerName: order.customerName,
      phoneNumber: order.phoneNumber,
      pickupNote: order.pickupNote,
      paymentMethod: parsedPaymentMethod,
      items: List.unmodifiable(
        order.items.map(
          (item) => OrderLineItem(
            menuItemId: item.menuItemId,
            name: item.name,
            unitPrice: item.unitPrice,
            quantity: item.quantity,
            subtotal: item.subtotal,
          ),
        ),
      ),
      totalPrice: order.totalAmount,
      status: order.status,
      estimatedWaitMinutes: order.estimatedWaitMinutes,
      pickupToken: order.pickupToken,
      createdAt: order.createdAt,
      updatedAt: order.updatedAt,
    );
  }
}
