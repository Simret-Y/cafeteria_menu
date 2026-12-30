import '../../domain/models/recommendation_models.dart';
import '../../domain/repositories/recommendation_repository.dart';
import '../../../menu/domain/entities/menu_item.dart';

class FakeRecommendationRepository implements RecommendationRepository {
  const FakeRecommendationRepository(this.menuItems);

  final List<MenuItem> menuItems;

  @override
  Future<RecommendationResponse> getRecommendations(
    RecommendationRequest request,
  ) async {
    request.validate();
    final excluded = request.excludedIngredients
        .map((value) => value.trim().toLowerCase())
        .where((value) => value.isNotEmpty)
        .toSet();
    final preferred = request.preferredCategories.toSet();

    final candidates = menuItems.where((item) {
      if (!item.isAvailable || item.price > request.maxPrice) return false;
      final searchable = '${item.name} ${item.description}'.toLowerCase();
      return !excluded.any(searchable.contains);
    }).toList();

    candidates.sort((left, right) {
      final scoreDifference =
          _score(right, preferred) - _score(left, preferred);
      if (scoreDifference != 0) return scoreDifference;
      final priceDifference = left.price.compareTo(right.price);
      if (priceDifference != 0) return priceDifference;
      return left.name.compareTo(right.name);
    });

    final items = candidates.take(5).map((item) {
      final categoryReason = preferred.contains(item.category)
          ? 'matches your ${item.category.toLowerCase()} preference'
          : 'is available within your selected budget';
      return RecommendationItem(
        menuItemId: item.id,
        reason:
            '${item.name} $categoryReason and has a ${item.prepTimeMinutes}-minute preparation time.',
      );
    }).toList();

    return RecommendationResponse(
      items: items,
      source: RecommendationSource.fallback,
    );
  }

  int _score(MenuItem item, Set<String> preferred) {
    var score = item.isAvailable ? 10 : 0;
    if (preferred.contains(item.category)) score += 20;
    score -= item.prepTimeMinutes;
    return score;
  }
}
