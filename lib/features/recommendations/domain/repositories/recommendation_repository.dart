import '../models/recommendation_models.dart';

abstract interface class RecommendationRepository {
  Future<RecommendationResponse> getRecommendations(
    RecommendationRequest request,
  );
}
