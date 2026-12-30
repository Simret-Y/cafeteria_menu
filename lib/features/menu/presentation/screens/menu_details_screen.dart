import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/async_state_views.dart';
import '../../../cart/presentation/providers/cart_providers.dart';
import '../../domain/entities/menu_item.dart';
import '../providers/menu_providers.dart';
import '../widgets/meal_visual.dart';

/// Displays full details, availability, preparation time, and quantity
/// selection for a single menu item fetched from `GET /menu/{id}` (with local
/// cache fallback).
class MenuDetailsScreen extends ConsumerWidget {
  const MenuDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allItems = ref.watch(menuItemsProvider);
    final selectedId = ref.watch(selectedMenuItemIdProvider);
    final effectiveId =
        selectedId ?? (allItems.isNotEmpty ? allItems.first.id : null);

    if (effectiveId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Menu Details')),
        bottomNavigationBar: const AppBottomNav(),
        body: AppEmptyView(
          title: 'Menu item not found',
          message: 'Choose a meal from the menu to view its details.',
          icon: Icons.restaurant_menu,
          actionLabel: 'Back to Menu',
          onAction: () => context.go(AppRoutes.home),
        ),
      );
    }

    final detailAsync = ref.watch(menuItemDetailProvider(effectiveId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Details'),
        actions: [
          IconButton(
            tooltip: 'Open Cart',
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              context.go(AppRoutes.cart);
            },
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(menuItemDetailProvider(effectiveId));
          try {
            await ref.read(menuItemDetailProvider(effectiveId).future);
          } catch (_) {
            // Failure is surfaced through detailAsync.when(error: ...); do not
            // let an unhandled exception escape RefreshIndicator.onRefresh.
          }
        },
        child: detailAsync.when(
          loading: () => const AppLoadingView(message: 'Loading meal details...'),
          error: (error, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: 360,
                child: AppErrorView(
                  title: "Couldn't load meal details",
                  message: error is ApiException
                      ? error.message
                      : 'Unable to load this meal right now. Please try again.',
                  onRetry: () =>
                      ref.invalidate(menuItemDetailProvider(effectiveId)),
                ),
              ),
            ],
          ),
          data: (item) {
            if (item.error != null) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: 360,
                    child: AppErrorView(
                      title: "Couldn't load meal details",
                      message: item.error is ApiException
                          ? (item.error as ApiException).message
                          : 'Unable to load this meal right now. Please try again.',
                      onRetry: () =>
                          ref.invalidate(menuItemDetailProvider(effectiveId)),
                    ),
                  ),
                ],
              );
            }
            if (item.item == null) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: 360,
                    child: AppEmptyView(
                      title: 'Menu item not found',
                      message: 'This meal may no longer be on today\'s menu.',
                      icon: Icons.restaurant_menu,
                      actionLabel: 'Back to Menu',
                      onAction: () => context.go(AppRoutes.home),
                    ),
                  ),
                ],
              );
            }
            return _MenuDetailsContent(item: item.item!);
          },
        ),
      ),
    );
  }
}

class _MenuDetailsContent extends ConsumerWidget {
  const _MenuDetailsContent({required this.item});

  final MenuItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final quantityMap = ref.watch(menuDetailQuantityProvider);
    final quantity = quantityMap[item.id] ?? 1;
    final subtotal = item.price * quantity;
    final availabilityColor = item.isAvailable
        ? theme.colorScheme.primary
        : theme.colorScheme.error;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: MealVisual(
                    imageKey: item.imageUrl,
                    size: 132,
                    iconSize: 64,
                  ),
                ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(label: Text(item.category)),
            Chip(
              avatar: Icon(
                item.isAvailable ? Icons.check_circle : Icons.cancel,
                size: 18,
                color: availabilityColor,
              ),
              label: Text(
                item.isAvailable ? 'Available' : 'Unavailable',
                style: TextStyle(color: availabilityColor),
              ),
            ),
            Chip(
              avatar: const Icon(Icons.schedule, size: 18),
              label: Text('~${item.prepTimeMinutes} min prep'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                item.name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              MealVisual.formatPrice(item.price),
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          item.description,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Text('Quantity', style: theme.textTheme.titleMedium),
                const Spacer(),
                IconButton(
                  key: const ValueKey('details_decrement_button'),
                  tooltip: 'Decrease quantity',
                  onPressed: item.isAvailable && quantity > 1
                      ? () => ref
                            .read(menuDetailQuantityProvider.notifier)
                            .decrement(item.id)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Semantics(
                  liveRegion: true,
                  label: 'Quantity: $quantity',
                  excludeSemantics: true,
                  child: Text(
                    '$quantity',
                    key: const ValueKey('details_quantity_text'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('details_increment_button'),
                  tooltip: 'Increase quantity',
                  onPressed: item.isAvailable
                      ? () => ref
                            .read(menuDetailQuantityProvider.notifier)
                            .increment(item.id)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const ValueKey('details_add_to_cart_button'),
          onPressed: item.isAvailable
              ? () {
                  ref
                      .read(cartProvider.notifier)
                      .addItem(item, quantity: quantity);
                  ref
                      .read(menuDetailQuantityProvider.notifier)
                      .reset(item.id);
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          'Added $quantity x ${item.name} to cart',
                        ),
                        action: SnackBarAction(
                          label: 'View Cart',
                          onPressed: () => context.go(AppRoutes.cart),
                        ),
                      ),
                    );
                }
              : null,
          icon: const Icon(Icons.add_shopping_cart),
          label: Text(
            item.isAvailable
                ? 'Add to Cart • ${MealVisual.formatPrice(subtotal)}'
                : 'Currently Unavailable',
          ),
        ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
