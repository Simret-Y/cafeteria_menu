import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../menu/presentation/providers/menu_providers.dart';
import '../../data/repositories/api_recommendation_repository.dart';
import '../../data/repositories/fake_recommendation_repository.dart';
import '../../domain/repositories/recommendation_repository.dart';

enum RecommendationRepositoryMode { fake, api }

final recommendationRepositoryModeProvider =
    Provider<RecommendationRepositoryMode>(
      (_) => RecommendationRepositoryMode.fake,
    );

final recommendationRepositoryProvider = Provider<RecommendationRepository>((
  ref,
) {
  if (ref.watch(recommendationRepositoryModeProvider) ==
      RecommendationRepositoryMode.api) {
    final repository = ApiRecommendationRepository(
      getAuthToken: () => ref.read(authRepositoryProvider).getIdToken(),
    );
    ref.onDispose(repository.close);
    return repository;
  }
  return FakeRecommendationRepository(ref.watch(menuItemsProvider));
});
