import 'package:sunplus/core/network/api_client.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/domain/movies_repository.dart';
import 'package:sunplus/features/reviews/domain/review.dart';

/// Implementación que consume el backend de SunPlus (proxy de TMDB).
class HttpMoviesRepository implements MoviesRepository {
  HttpMoviesRepository(this._api);

  final ApiClient _api;

  @override
  Future<Paged<Movie>> fetch(MovieQuery query, {int page = 1}) async {
    final (path, params) = switch (query) {
      CategoryQuery(:final category) => ('movies/${category.slug}', <String, dynamic>{}),
      SearchQuery(:final text) => ('movies/search', <String, dynamic>{'query': text}),
      GenreQuery(:final genreId) => ('movies/discover', <String, dynamic>{'genre': genreId}),
    };
    final json = await _api.getJson(path, query: {...params, 'page': page});
    return Paged.fromJson(json, Movie.fromJson);
  }

  @override
  Future<MovieDetail> getDetail(int id) async => MovieDetail.fromJson(await _api.getJson('movies/$id'));

  @override
  Future<List<Genre>> getGenres() async =>
      parseJsonList((await _api.getJson('genres'))['genres'], Genre.fromJson);

  @override
  Future<List<Movie>> getStreamableMovies() async =>
      parseJsonList((await _api.getJson('streams'))['results'], Movie.fromJson);

  @override
  Future<ReviewPage> getReviews(int movieId, {int page = 1}) async =>
      ReviewPage.fromJson(await _api.getJson('movies/$movieId/reviews', query: {'page': page}), movieId: movieId);
}
