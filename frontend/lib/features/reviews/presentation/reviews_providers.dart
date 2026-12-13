import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunplus/core/supabase/supabase_setup.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';
import 'package:sunplus/features/reviews/data/supabase_reviews_repository.dart';
import 'package:sunplus/features/reviews/domain/review.dart';
import 'package:sunplus/features/reviews/domain/reviews_repository.dart';

final reviewsRepositoryProvider = Provider<ReviewsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? const UnavailableReviewsRepository() : SupabaseReviewsRepository(client);
});

/// Reseñas de usuarios de SunPlus para una película.
final communityReviewsProvider = FutureProvider.autoDispose.family<List<Review>, int>(
  (ref, movieId) => ref.watch(reviewsRepositoryProvider).forMovie(movieId),
);

/// Reseñas de TMDB para una película (vía backend).
final tmdbReviewsProvider = FutureProvider.autoDispose.family<ReviewPage, int>(
  (ref, movieId) => ref.watch(moviesRepositoryProvider).getReviews(movieId),
);

/// Reseñas del usuario con sesión.
final myReviewsProvider = FutureProvider.autoDispose<List<Review>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  return ref.watch(reviewsRepositoryProvider).byUser(userId);
});
