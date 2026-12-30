enum RecommendationSource { gemini, fallback }

class RecommendationRequest {
  const RecommendationRequest({
    required this.preferredCategories,
    required this.maxPrice,
    required this.excludedIngredients,
  });

  final List<String> preferredCategories;
  final double maxPrice;
  final List<String> excludedIngredients;

  Map<String, dynamic> toJson() => {
    'preferredCategories': preferredCategories,
    'maxPrice': maxPrice,
    'excludedIngredients': excludedIngredients,
  };

  void validate() {
    if (preferredCategories.isEmpty) {
      throw const FormatException('Select at least one preferred category.');
    }
    if (maxPrice <= 0) {
      throw const FormatException('Maximum price must be greater than zero.');
    }
  }
}

class RecommendationItem {
  const RecommendationItem({required this.menuItemId, required this.reason});

  factory RecommendationItem.fromJson(Map<String, dynamic> json) {
    final menuItemId = json['menuItemId'];
    final reason = json['reason'];
    if (menuItemId is! String ||
        menuItemId.trim().isEmpty ||
        reason is! String ||
        reason.trim().isEmpty) {
      throw const FormatException(
        'Each recommendation must contain a valid menuItemId and reason.',
      );
    }
    return RecommendationItem(
      menuItemId: menuItemId.trim(),
      reason: reason.trim(),
    );
  }

  final String menuItemId;
  final String reason;
}

class RecommendationResponse {
  const RecommendationResponse({required this.items, required this.source});

  final List<RecommendationItem> items;
  final RecommendationSource source;
}
