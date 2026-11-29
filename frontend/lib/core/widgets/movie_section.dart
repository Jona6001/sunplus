import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/widgets/movie_poster_card.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';

/// Título de sección con acción opcional "Ver todo".
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.subtitle, this.onSeeAll});

  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 8, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                if (subtitle != null)
                  Text(subtitle!, style: text.bodySmall?.copyWith(color: AppColors.textMuted)),
              ],
            ),
          ),
          if (onSeeAll != null) TextButton(onPressed: onSeeAll, child: const Text('Ver todo')),
        ],
      ),
    );
  }
}

/// Fila horizontal de pósters a partir de un [AsyncValue].
class MovieSection extends StatelessWidget {
  const MovieSection({
    super.key,
    required this.title,
    required this.movies,
    this.subtitle,
    this.onSeeAll,
    this.onRetry,
  });

  static const _cardWidth = 120.0;
  static const _rowHeight = 228.0;

  final String title;
  final String? subtitle;
  final AsyncValue<List<Movie>> movies;
  final VoidCallback? onSeeAll;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    // Si cargó bien pero vino vacía, no se muestra la sección.
    if (movies case AsyncData(value: final list) when list.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title, subtitle: subtitle, onSeeAll: onSeeAll),
        movies.when(
          data: (list) => SizedBox(
            height: _rowHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => MoviePosterCard(movie: list[i], width: _cardWidth),
            ),
          ),
          loading: () => const SizedBox(height: _rowHeight, child: _SkeletonRow(cardWidth: _cardWidth)),
          error: (error, _) => ErrorView(error: error, onRetry: onRetry, compact: true),
        ),
      ],
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this.cardWidth});

  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (_, _) => SizedBox(
        width: cardWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: DecoratedBox(
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 8),
            Container(height: 10, width: cardWidth * 0.7, color: AppColors.surface),
          ],
        ),
      ),
    );
  }
}
