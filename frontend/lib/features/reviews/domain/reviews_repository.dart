import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/reviews/domain/review.dart';

/// Reseñas de los usuarios de SunPlus (las de TMDB vienen del backend).
abstract interface class ReviewsRepository {
  /// Reseñas públicas de una película, de la más reciente a la más vieja.
  Future<List<Review>> forMovie(int movieId);

  /// Reseñas que escribió un usuario.
  Future<List<Review>> byUser(String userId);

  /// Crea o actualiza la reseña del usuario para esa película.
  Future<void> save({required Movie movie, required int rating, required String comment});

  Future<void> delete(int movieId);
}
