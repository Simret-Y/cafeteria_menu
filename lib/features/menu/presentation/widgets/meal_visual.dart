import 'package:flutter/material.dart';

/// Shared image/icon and currency formatting helpers for menu and cart UI.
class MealVisual extends StatelessWidget {
  const MealVisual({
    super.key,
    required this.imageKey,
    this.size = 56,
    this.iconSize = 28,
    this.semanticLabel,
  });

  /// Accepts either a nullable HTTP(S) image URL from the FastAPI backend or
  /// a legacy prototype icon key (`'sandwich'`, `'pasta'`, etc.).
  final String? imageKey;
  final double size;
  final double iconSize;
  final String? semanticLabel;

  static String formatPrice(double price) => '${price.toStringAsFixed(0)} ETB';

  bool get _isNetworkUrl {
    final value = imageKey?.trim();
    if (value == null || value.isEmpty) return false;
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasAuthority) return false;
    return uri.scheme == 'http' || uri.scheme == 'https';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fallback = _buildIconContainer(colorScheme);

    if (!_isNetworkUrl) {
      return fallback;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network(
          imageKey!.trim(),
          fit: BoxFit.cover,
          semanticLabel: semanticLabel,
          excludeFromSemantics: semanticLabel == null,
          errorBuilder: (_, _, _) => fallback,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              width: size,
              height: size,
              color: colorScheme.primaryContainer,
              alignment: Alignment.center,
              child: SizedBox(
                width: iconSize * 0.75,
                height: iconSize * 0.75,
                child: const CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIconContainer(ColorScheme colorScheme) {
    final icon = switch (imageKey) {
      'sandwich' => Icons.lunch_dining,
      'pasta' => Icons.ramen_dining,
      'breakfast' => Icons.bakery_dining,
      'wrap' => Icons.fastfood,
      'coffee' => Icons.local_cafe,
      'juice' => Icons.local_drink,
      'snack' => Icons.tapas,
      _ => Icons.restaurant_menu,
    };

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: iconSize, color: colorScheme.onPrimaryContainer),
      ),
    );
  }
}
