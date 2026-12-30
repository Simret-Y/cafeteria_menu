import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/async_state_views.dart';
import '../../../auth/presentation/providers/auth_form_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../cart/presentation/providers/cart_providers.dart';
import '../../domain/entities/menu_item.dart';
import '../providers/menu_providers.dart';
import '../widgets/meal_visual.dart';

/// Customer home screen displaying daily menu highlights, category filtering,
/// search, pull-to-refresh, async loading/error/empty states, and quick cart
/// additions.
class CustomerHomeScreen extends ConsumerWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayName = ref.watch(customerDisplayNameProvider);
    final catalogAsync = ref.watch(menuCatalogProvider);
    final categories = ref.watch(menuCategoriesProvider);
    final selectedCategory = ref.watch(selectedMenuCategoryProvider);
    final searchQuery = ref.watch(menuSearchQueryProvider);
    final items = ref.watch(filteredMenuItemsProvider);
    final cartCount = ref.watch(cartItemCountProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            tooltip: 'AI Recommendations',
            onPressed: () => context.push(AppRoutes.recommendations),
            icon: const Icon(Icons.auto_awesome),
          ),
          IconButton(
            tooltip: 'Open Cart',
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              context.go(AppRoutes.cart);
            },
            icon: Badge.count(
              count: cartCount,
              isLabelVisible: cartCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () async {
              await ref.read(authProvider.notifier).signOutFirebase();
              if (context.mounted) {
                context.go(AppRoutes.login);
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(),
      body: catalogAsync.value?.error != null
          ? AppErrorView(
              title: "Couldn't load menu",
              message: catalogAsync.value!.error is ApiException
                  ? (catalogAsync.value!.error as ApiException).message
                  : 'Unable to load the menu right now. Please try again.',
              onRetry: () =>
                  ref.read(menuCatalogProvider.notifier).refresh(),
            )
          : RefreshIndicator(
        onRefresh: () => ref.read(menuCatalogProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome, ${displayName ?? 'Customer'}!',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Browse today\'s menu and pre-order to skip the queue.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        tapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () => context.push(AppRoutes.recommendations),
                      child: const Text('AI Picks'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ...catalogAsync.when(
              loading: () => const [
                SizedBox(
                  height: 260,
                  child: AppLoadingView(message: "Loading today's menu..."),
                ),
              ],
              error: (error, _) => [
                SizedBox(
                  height: 280,
                  child: AppErrorView(
                    title: "Couldn't load menu",
                    message: error is ApiException
                        ? error.message
                        : 'Unable to load the menu right now. Please try again.',
                    onRetry: () =>
                        ref.read(menuCatalogProvider.notifier).refresh(),
                  ),
                ),
              ],
              data: (catalog) => [
                if (catalog.isFromCache) ...[
                  _OfflineCacheBanner(
                    onRetry: () =>
                        ref.read(menuCatalogProvider.notifier).refresh(),
                  ),
                  const SizedBox(height: 12),
                ],
                if (catalog.items.isEmpty)
                  SizedBox(
                    height: 260,
                    child: AppEmptyView(
                      title: 'No menu items available',
                      message: 'Check back later or pull down to refresh.',
                      icon: Icons.restaurant_menu,
                      actionLabel: 'Refresh',
                      onAction: () =>
                          ref.read(menuCatalogProvider.notifier).refresh(),
                    ),
                  )
                else ...[
                  TextField(
                    key: const ValueKey('menu_search_field'),
                    decoration: InputDecoration(
                      hintText: 'Search meals, drinks, or snacks...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              onPressed: () => ref
                                  .read(menuSearchQueryProvider.notifier)
                                  .clear(),
                              icon: const Icon(Icons.clear),
                            )
                          : null,
                    ),
                    onChanged: (value) =>
                        ref.read(menuSearchQueryProvider.notifier).update(value),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return ChoiceChip(
                          label: Text(category),
                          selected: category == selectedCategory,
                          onSelected: (_) => ref
                              .read(selectedMenuCategoryProvider.notifier)
                              .select(category),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "TODAY'S MENU",
                    style: theme.textTheme.titleSmall?.copyWith(
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 48,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 8),
                          const Text('No menu items match your filter.'),
                        ],
                      ),
                    )
                  else
                    for (final item in items) ...[
                      _MenuItemCard(item: item),
                      const SizedBox(height: 12),
                    ],
                ],
              ],
            ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineCacheBanner extends StatelessWidget {
  const _OfflineCacheBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('menu_offline_cache_banner'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.cloud_off,
                size: 18,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Showing cached menu. Pull down to refresh.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItemCard extends ConsumerWidget {
  const _MenuItemCard({required this.item});

  final MenuItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final statusColor = item.isAvailable
        ? theme.colorScheme.primary
        : theme.colorScheme.error;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          ref.read(selectedMenuItemIdProvider.notifier).select(item.id);
          context.push(AppRoutes.menuDetails);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MealVisual(imageKey: item.imageUrl ?? 'meal'),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          MealVisual.formatPrice(item.price),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.isAvailable ? 'Available' : 'Unavailable',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(selectedMenuItemIdProvider.notifier)
                                    .select(item.id);
                                context.push(AppRoutes.menuDetails);
                              },
                              child: const Text('View Details'),
                            ),
                            FilledButton.tonal(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                tapTargetSize: MaterialTapTargetSize.padded,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: item.isAvailable
                                  ? () {
                                      ref
                                          .read(cartProvider.notifier)
                                          .addItem(item);
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '${item.name} added to cart',
                                            ),
                                            action: SnackBarAction(
                                              label: 'Cart',
                                              onPressed: () =>
                                                  context.go(AppRoutes.cart),
                                            ),
                                          ),
                                        );
                                    }
                                  : null,
                              child: const Text('Add'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
