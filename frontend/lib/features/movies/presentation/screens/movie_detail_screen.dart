import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/app_network_image.dart';
import 'package:sunplus/core/widgets/movie_section.dart';
import 'package:sunplus/core/widgets/rating_badge.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/cinema/presentation/cinema_providers.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/history/presentation/history_controller.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';
import 'package:sunplus/features/movies/presentation/widgets/cast_list.dart';
import 'package:sunplus/features/reviews/presentation/reviews_section.dart';

class MovieDetailScreen extends ConsumerWidget {
  const MovieDetailScreen({super.key, required this.movieId});

  final int movieId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(movieDetailProvider(movieId));

    return detail.when(
      data: (d) => Scaffold(body: _DetailBody(detail: d)),
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(error: error, onRetry: () => ref.invalidate(movieDetailProvider(movieId))),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail});

  final MovieDetail detail;

  @override
  Widget build(BuildContext context) {
    final movie = detail.movie;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: AppColors.textMuted);

    final facts = [
      if (movie.year != null) '${movie.year}',
      if (detail.runtime != null) formatRuntime(detail.runtime),
    ];

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 240,
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                AppNetworkImage(url: movie.backdropUrl ?? movie.posterUrl),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x66000000), Colors.transparent, AppColors.background],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 104,
                        height: 156,
                        child: AppNetworkImage(url: movie.posterUrl, memCacheWidth: 342),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(movie.title, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                          if (detail.tagline case final tagline? when tagline.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(tagline, style: muted?.copyWith(fontStyle: FontStyle.italic)),
                            ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (movie.voteAverage > 0) RatingBadge(rating: movie.voteAverage, compact: false),
                              if (facts.isNotEmpty) Text(facts.join(' · '), style: muted),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _PlayActions(detail: detail),
                if (detail.genres.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final g in detail.genres) Chip(label: Text(g.name))],
                  ),
                ],
                const SizedBox(height: 20),
                Text('Sinopsis', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  movie.overview.isEmpty ? 'Sin sinopsis disponible en este idioma.' : movie.overview,
                  style: text.bodyMedium?.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ),
        if (detail.cast.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SectionHeader(title: 'Reparto')),
          SliverToBoxAdapter(child: CastList(cast: detail.cast)),
        ],
        SliverToBoxAdapter(child: ReviewsSection(movie: movie)),
        if (detail.similar.isNotEmpty)
          SliverToBoxAdapter(child: MovieSection(title: 'Similares', movies: AsyncData(detail.similar))),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}

/// Botones "Comprar boletos", "Reproducir / Continuar" y "Ver tráiler".
class _PlayActions extends ConsumerWidget {
  const _PlayActions({required this.detail});

  final MovieDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = detail.movie.id;
    final stream = detail.stream;
    final trailer = detail.trailer;
    final text = Theme.of(context).textTheme;

    // Historial → mostrar "Continuar desde 12:34" si ya se empezó.
    final history = ref.watch(historyControllerProvider).value ?? const <HistoryEntry>[];
    final entry = history.where((e) => e.movieId == id && e.kind == WatchKind.movie).firstOrNull;
    final canResume = entry?.canResume ?? false;

    final inTheaters = ref.watch(inTheatersProvider(detail.movie));
    final noTrailer = Text(
      'No hay tráiler disponible para esta película.',
      style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
    );

    if (stream == null && trailer == null && !inTheaters) return noTrailer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (inTheaters) ...[
          FilledButton.icon(
            onPressed: () => context.push('/movie/$id/showtimes'),
            icon: const Icon(Icons.confirmation_number_rounded),
            label: const Text('Comprar boletos'),
          ),
          const SizedBox(height: 10),
        ],
        if (stream != null) ...[
          FilledButton.icon(
            onPressed: () => context.push('/movie/$id/watch'),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(
              canResume
                  ? 'Continuar desde ${formatDuration(Duration(seconds: entry!.positionSeconds))}'
                  : 'Reproducir película',
            ),
          ),
          if (canResume) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(value: entry!.progress, minHeight: 3, borderRadius: BorderRadius.circular(2)),
          ],
          const SizedBox(height: 6),
          Text(stream.credits, style: text.labelSmall?.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 10),
        ],
        if (trailer != null)
          OutlinedButton.icon(
            onPressed: () => context.push('/movie/$id/trailer'),
            icon: const Icon(Icons.smart_display_outlined),
            label: const Text('Ver tráiler'),
          )
        else if (stream == null)
          noTrailer,
      ],
    );
  }
}
