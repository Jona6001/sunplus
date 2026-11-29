import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunplus/core/network/api_client.dart';
import 'package:sunplus/features/movies/data/movies_repository_impl.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/domain/movies_repository.dart';

final moviesRepositoryProvider = Provider<MoviesRepository>(
  (ref) => HttpMoviesRepository(ref.watch(apiClientProvider)),
);

/// Primera página de una categoría (filas del inicio).
final categoryPreviewProvider = FutureProvider.autoDispose.family<List<Movie>, MovieCategory>((ref, category) async {
  final page = await ref.watch(moviesRepositoryProvider).fetch(CategoryQuery(category));
  return page.results;
});

final movieDetailProvider = FutureProvider.autoDispose.family<MovieDetail, int>(
  (ref, id) => ref.watch(moviesRepositoryProvider).getDetail(id),
);

final genresProvider = FutureProvider<List<Genre>>((ref) => ref.watch(moviesRepositoryProvider).getGenres());

final streamableMoviesProvider = FutureProvider.autoDispose<List<Movie>>(
  (ref) => ref.watch(moviesRepositoryProvider).getStreamableMovies(),
);
