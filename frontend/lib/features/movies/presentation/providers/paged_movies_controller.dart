import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';

@immutable
class PagedMoviesState {
  const PagedMoviesState({
    required this.movies,
    required this.page,
    required this.totalPages,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<Movie> movies;
  final int page;
  final int totalPages;
  final bool isLoadingMore;
  final Object? loadMoreError;

  bool get hasMore => page < totalPages;

  PagedMoviesState copyWith({
    List<Movie>? movies,
    int? page,
    int? totalPages,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearError = false,
  }) => PagedMoviesState(
    movies: movies ?? this.movies,
    page: page ?? this.page,
    totalPages: totalPages ?? this.totalPages,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreError: clearError ? null : (loadMoreError ?? this.loadMoreError),
  );
}

/// Lista paginada con scroll infinito para búsqueda, categorías y géneros.
final pagedMoviesProvider = AsyncNotifierProvider.autoDispose
    .family<PagedMoviesController, PagedMoviesState, MovieQuery>(PagedMoviesController.new);

class PagedMoviesController extends AsyncNotifier<PagedMoviesState> {
  PagedMoviesController(this.query);

  final MovieQuery query;

  @override
  Future<PagedMoviesState> build() async {
    final first = await ref.watch(moviesRepositoryProvider).fetch(query);
    return PagedMoviesState(
      movies: _unique(first.results, const {}),
      page: first.page,
      totalPages: first.totalPages,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || state.isLoading || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true, clearError: true));
    try {
      final next = await ref.read(moviesRepositoryProvider).fetch(query, page: current.page + 1);
      if (!ref.mounted) return;
      final seen = current.movies.map((m) => m.id).toSet();
      state = AsyncData(
        current.copyWith(
          movies: [...current.movies, ..._unique(next.results, seen)],
          page: next.page,
          totalPages: next.totalPages,
          isLoadingMore: false,
        ),
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(isLoadingMore: false, loadMoreError: error));
    }
  }

  /// TMDB a veces repite películas entre páginas.
  static List<Movie> _unique(List<Movie> movies, Set<int> alreadySeen) {
    final seen = {...alreadySeen};
    return movies.where((m) => seen.add(m.id)).toList();
  }
}
