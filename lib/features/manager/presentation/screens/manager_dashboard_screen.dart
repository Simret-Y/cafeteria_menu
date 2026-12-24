import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/presentation/providers/menu_providers.dart';
import '../../../menu/presentation/widgets/meal_visual.dart';

class ManagerDashboardScreen extends ConsumerWidget {
  const ManagerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menu = ref.watch(managerMenuItemsProvider);
    final availabilityUpdate = ref.watch(menuAvailabilityUpdateProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Manager Dashboard')),
      bottomNavigationBar: const AppBottomNav(),
      body: menu.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not load menu items.\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (items) {
          final availableCount =
              items.where((item) => item.isAvailable).length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      label: 'Menu Items',
                      value: '${items.length}',
                      icon: Icons.restaurant_menu,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      label: 'Available',
                      value: '$availableCount',
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (availabilityUpdate.hasError)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    color: theme.colorScheme.errorContainer,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'The availability update could not be saved.',
                      ),
                    ),
                  ),
                ),
              if (items.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'No menu items',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                for (final item in items) ...[
                  _ManagerItemCard(
                    item: item,
                    updating: availabilityUpdate.isLoading,
                    onAvailabilityChanged: (value) async {
                      await ref
                          .read(menuAvailabilityUpdateProvider.notifier)
                          .updateAvailability(item.id, value);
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(value, style: theme.textTheme.headlineSmall),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _ManagerItemCard extends StatelessWidget {
  const _ManagerItemCard({
    required this.item,
    required this.updating,
    required this.onAvailabilityChanged,
  });

  final MenuItem item;
  final bool updating;
  final ValueChanged<bool> onAvailabilityChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MealVisual(imageKey: item.imageUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    MealVisual.formatPrice(item.price),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(item.isAvailable ? 'Available' : 'Unavailable'),
                      const Spacer(),
                      Switch(
                        value: item.isAvailable,
                        onChanged: updating ? null : onAvailabilityChanged,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
