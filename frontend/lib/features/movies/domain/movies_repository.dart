import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/reviews/domain/review.dart';

/// Contrato de acceso a películas. La UI depende de esto, no de HTTP.
abstract interface class MoviesRepository {
  Future<Paged<Movie>> fetch(MovieQuery query, {int page = 1});

  Future<MovieDetail> getDetail(int id);

  Future<List<Genre>> getGenres();

  /// Películas que se pueden ver completas (catálogo legal).
  Future<List<Movie>> getStreamableMovies();

  /// Reseñas públicas de TMDB (en español o, si no hay, en inglés).
  Future<ReviewPage> getReviews(int movieId, {int page = 1});
}
