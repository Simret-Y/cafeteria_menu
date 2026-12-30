import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../cart/presentation/providers/cart_providers.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/presentation/providers/menu_providers.dart';
import '../../../menu/presentation/widgets/meal_visual.dart';
import '../../domain/models/recommendation_models.dart';
import '../providers/recommendation_providers.dart';

enum _RecommendationState {
  initial,
  consent,
  loading,
  success,
  fallback,
  empty,
  error,
  declined,
}

class RecommendationsScreen extends ConsumerStatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  ConsumerState<RecommendationsScreen> createState() =>
      _RecommendationsScreenState();
}

class _RecommendationsScreenState extends ConsumerState<RecommendationsScreen> {
  final Set<String> _preferences = {};
  final _maxPriceController = TextEditingController(text: '250');
  final _excludedIngredientsController = TextEditingController();

  _RecommendationState _state = _RecommendationState.initial;
  RecommendationResponse? _response;
  String? _errorMessage;
  bool _requestInProgress = false;

  @override
  void initState() {
    super.initState();
    _preferences.addAll(_availableCategories(ref.read(menuCategoriesProvider)));
  }

  @override
  void dispose() {
    _maxPriceController.dispose();
    _excludedIngredientsController.dispose();
    super.dispose();
  }

  RecommendationRequest _buildRequest() {
    final maxPrice = double.tryParse(_maxPriceController.text.trim());
    if (maxPrice == null || maxPrice <= 0) {
      throw const FormatException('Enter a maximum price greater than zero.');
    }
    final validPreferences = _preferences
        .where(
          (category) =>
              _availableCategories(ref.read(menuCategoriesProvider))
                  .contains(category),
        )
        .toSet();
    if (validPreferences.isEmpty) {
      throw const FormatException('Select at least one preferred category.');
    }

    return RecommendationRequest(
      preferredCategories: validPreferences.toList(),
      maxPrice: maxPrice,
      excludedIngredients: _excludedIngredientsController.text
          .split(',')
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList(),
    );
  }

  void _showConsent() {
    try {
      _buildRequest();
      setState(() {
        _state = _RecommendationState.consent;
        _errorMessage = null;
      });
    } on FormatException catch (error) {
      setState(() {
        _state = _RecommendationState.error;
        _errorMessage = error.message;
      });
    }
  }

  Future<void> _acceptConsent() async {
    if (_requestInProgress) return;
    late final RecommendationRequest request;
    try {
      request = _buildRequest();
    } on FormatException catch (error) {
      setState(() {
        _state = _RecommendationState.error;
        _errorMessage = error.message;
      });
      return;
    }

    setState(() {
      _requestInProgress = true;
      _state = _RecommendationState.loading;
      _errorMessage = null;
    });

    try {
      final response = await ref
          .read(recommendationRepositoryProvider)
          .getRecommendations(request);
      if (!mounted) return;
      setState(() {
        _response = response;
        _requestInProgress = false;
        _state = response.items.isEmpty
            ? _RecommendationState.empty
            : response.source == RecommendationSource.fallback
            ? _RecommendationState.fallback
            : _RecommendationState.success;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _requestInProgress = false;
        _state = _RecommendationState.error;
        _errorMessage = _readableError(error);
      });
    }
  }

  void _declineConsent() {
    setState(() {
      _requestInProgress = false;
      _response = null;
      _state = _RecommendationState.declined;
    });
  }

  void _resetToPreferences() {
    setState(() {
      _requestInProgress = false;
      _response = null;
      _errorMessage = null;
      _state = _RecommendationState.initial;
    });
  }

  List<String> _availableCategories(List<String> categories) => categories
      .where((category) => category != 'All' && category.trim().isNotEmpty)
      .toList();

  void _reconcilePreferences(List<String> categories) {
    final available = _availableCategories(categories).toSet();
    final retained = _preferences.where(available.contains).toSet();
    if (retained.length == _preferences.length &&
        retained.containsAll(_preferences)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _preferences
          ..clear()
          ..addAll(retained);
      });
    });
  }

  String _readableError(Object error) {
    final message = error.toString();
    if (message.startsWith('ApiException')) {
      final separator = message.indexOf(': ');
      return separator >= 0 ? message.substring(separator + 2) : message;
    }
    if (error is FormatException) return error.message;
    return 'We could not load recommendations. Please try again.';
  }

  @override
  Widget build(BuildContext context) {
    final categories = _availableCategories(ref.watch(menuCategoriesProvider));
    ref.listen<List<String>>(menuCategoriesProvider, (_, next) {
      _reconcilePreferences(next);
    });
    if (_preferences.isEmpty && categories.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _preferences.addAll(categories));
      });
    }
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('AI Recommendations')),
      bottomNavigationBar: const AppBottomNav(),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: switch (_state) {
          _RecommendationState.initial => _buildPreferences(categories, theme),
          _RecommendationState.consent => _buildConsent(theme),
          _RecommendationState.loading => _buildLoading(theme),
          _RecommendationState.success ||
          _RecommendationState.fallback ||
          _RecommendationState.empty => _buildResults(theme),
          _RecommendationState.error => _buildError(theme),
          _RecommendationState.declined => _buildDeclined(theme),
        },
      ),
    );
  }

  Widget _buildPreferences(List<String> categories, ThemeData theme) {
    return ListView(
      key: const ValueKey('recommendation_preferences'),
      padding: const EdgeInsets.all(16),
      children: [
        _InfoCard(
          icon: Icons.auto_awesome,
          title: 'Personalized meal recommendations',
          message: 'Choose preferences, then review the disclosure before any preferences are sent to the cafeteria backend.',
        ),
        const SizedBox(height: 16),
        Text(
          'Preferred categories',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in categories)
              FilterChip(
                label: Text(category),
                selected: _preferences.contains(category),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _preferences.add(category);
                    } else {
                      _preferences.remove(category);
                    }
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _maxPriceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Maximum price',
            prefixText: 'ETB ',
            helperText: 'The highest price you want to consider.',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _excludedIngredientsController,
          decoration: const InputDecoration(
            labelText: 'Excluded ingredients',
            hintText: 'e.g. peanuts, dairy',
            helperText: 'Separate ingredients with commas.',
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: categories.isEmpty ? null : _showConsent,
          icon: const Icon(Icons.shield_outlined),
          label: const Text('Continue to Consent'),
        ),
        if (categories.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Menu categories are unavailable. Please try again later.',
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  Widget _buildConsent(ThemeData theme) {
    final isApiMode =
        ref.watch(recommendationRepositoryModeProvider) ==
        RecommendationRepositoryMode.api;
    return ListView(
      key: const ValueKey('recommendation_consent'),
      padding: const EdgeInsets.all(16),
      children: [
        Icon(
          Icons.privacy_tip_outlined,
          size: 56,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          'AI recommendation consent',
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Text(
          isApiMode
              ? 'This feature uses AI to recommend cafeteria meals. If you '
                    'agree, your selected food preferences are sent to the '
                    'cafeteria backend. Relevant menu information and your '
                    'selected preferences may be forwarded to Google Gemini '
                    'for processing.'
              : 'This feature is currently using a local fallback '
                    'recommender. It ranks menu items already available in '
                    'the app on this device. No preferences are sent to the '
                    'cafeteria backend or Google Gemini.',
        ),
        const SizedBox(height: 12),
        if (isApiMode)
          const Text(
            'Passwords, authentication tokens, and phone numbers must never be '
            'sent to Gemini.',
          ),
        const SizedBox(height: 12),
        const Text(
          'You can choose not to use AI recommendations. Declining sends no '
          'recommendation request.',
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _acceptConsent,
          child: const Text('Agree and Continue'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _declineConsent,
          child: const Text('Cancel / Not Now'),
        ),
      ],
    );
  }

  Widget _buildLoading(ThemeData theme) {
    return Center(
      key: const ValueKey('recommendation_loading'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Finding meals for you...',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Please wait. Another request cannot start until this one finishes.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(ThemeData theme) {
    final items = ref.watch(menuItemsProvider);
    final byId = {for (final item in items) item.id: item};
    final recommendations = (_response?.items ?? [])
        .map(
          (recommendation) => (
            item: byId[recommendation.menuItemId],
            recommendation: recommendation,
          ),
        )
        .where((entry) => entry.item != null)
        .toList();

    return ListView(
      key: const ValueKey('recommendation_results'),
      padding: const EdgeInsets.all(16),
      children: [
        if (_state == _RecommendationState.fallback)
          const _InfoCard(
            icon: Icons.info_outline,
            title: 'Fallback recommendations',
            message: 'The cafeteria fallback recommender is being used. These are ranked from the available menu.',
          ),
        if (_state == _RecommendationState.empty)
          const _InfoCard(
            icon: Icons.search_off,
            title: 'No suitable recommendations',
            message: 'No available menu items matched your preferences. Try changing your budget or exclusions.',
          ),
        if (_state == _RecommendationState.success)
          const _InfoCard(
            icon: Icons.auto_awesome,
            title: 'AI recommendations',
            message: 'These picks were returned by the recommendation service.',
          ),
        const SizedBox(height: 16),
        if (recommendations.isEmpty && _state != _RecommendationState.empty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'The returned recommendations could not be matched to menu items.',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          for (var i = 0; i < recommendations.length; i++) ...[
            _RecommendationCard(
              item: recommendations[i].item!,
              reason: recommendations[i].recommendation.reason,
              rank: i + 1,
              onAdd: () => _addToCart(recommendations[i].item!),
            ),
            const SizedBox(height: 12),
          ],
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _resetToPreferences,
          child: const Text('Change Preferences'),
        ),
      ],
    );
  }

  Widget _buildError(ThemeData theme) {
    return Center(
      key: const ValueKey('recommendation_error'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(
              _errorMessage ??
                  'We could not load recommendations. Please try again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _resetToPreferences,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeclined(ThemeData theme) {
    return Center(
      key: const ValueKey('recommendation_declined'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_off_outlined,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'AI recommendations are inactive.',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'No recommendation request was sent. You can return to preferences whenever you want.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _resetToPreferences,
              child: const Text('Return'),
            ),
          ],
        ),
      ),
    );
  }

  void _addToCart(MenuItem item) {
    ref.read(cartProvider.notifier).addItem(item);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${item.name} added to cart'),
          action: SnackBarAction(
            label: 'Cart',
            onPressed: () => context.go(AppRoutes.cart),
          ),
        ),
      );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.onPrimaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(message),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.item,
    required this.reason,
    required this.rank,
    required this.onAdd,
  });

  final MenuItem item;
  final String reason;
  final int rank;
  final VoidCallback onAdd;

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
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        child: Text(
                          '$rank',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.category} · ${item.prepTimeMinutes} min · ${MealVisual.formatPrice(item.price)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(reason),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: onAdd,
              style: FilledButton.styleFrom(minimumSize: const Size(64, 36)),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}
