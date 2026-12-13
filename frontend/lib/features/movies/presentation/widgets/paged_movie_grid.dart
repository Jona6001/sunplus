import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/widgets/movie_poster_card.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/presentation/providers/paged_movies_controller.dart';

/// Grilla de pósters con scroll infinito para cualquier [MovieQuery].
class PagedMovieGrid extends ConsumerWidget {
  const PagedMovieGrid({
    super.key,
    required this.query,
    this.emptyTitle = 'Sin resultados',
    this.emptyMessage,
    this.onMovieTap,
    this.header,
  });

  final MovieQuery query;
  final String emptyTitle;
  final String? emptyMessage;

  /// Qué hacer al tocar un póster. Por defecto abre el detalle.
  final void Function(Movie movie)? onMovieTap;

  /// Contenido opcional arriba de la grilla (se desplaza con ella).
  final Widget? header;

  /// Distancia al final (px) a la que se pide la siguiente página.
  static const _loadMoreThreshold = 600.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = pagedMoviesProvider(query);
    final state = ref.watch(provider);

    return state.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(provider)),
      data: (data) {
        if (data.movies.isEmpty) {
          return EmptyView(icon: Icons.movie_filter_outlined, title: emptyTitle, message: emptyMessage);
        }
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            final metrics = notification.metrics;
            if (metrics.axis == Axis.vertical && metrics.extentAfter < _loadMoreThreshold) {
              ref.read(provider.notifier).loadMore();
            }
            return false;
          },
          child: CustomScrollView(
            slivers: [
              if (header != null) SliverToBoxAdapter(child: header),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 150,
                    childAspectRatio: 0.52,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: data.movies.length,
                  itemBuilder: (_, i) {
                    final movie = data.movies[i];
                    return MoviePosterCard(
                      movie: movie,
                      onTap: onMovieTap == null ? null : () => onMovieTap!(movie),
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: switch (data) {
                    PagedMoviesState(isLoadingMore: true) => const LoadingView(),
                    PagedMoviesState(loadMoreError: final Object error) => ErrorView(
                      error: error,
                      compact: true,
                      onRetry: () => ref.read(provider.notifier).loadMore(),
                    ),
                    _ => const SizedBox.shrink(),
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
