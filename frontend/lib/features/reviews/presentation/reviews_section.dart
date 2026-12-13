import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/app_network_image.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';
import 'package:sunplus/features/auth/presentation/require_sign_in.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/reviews/domain/review.dart';
import 'package:sunplus/features/reviews/presentation/review_editor_sheet.dart';
import 'package:sunplus/features/reviews/presentation/reviews_providers.dart';
import 'package:sunplus/features/reviews/presentation/widgets/star_rating.dart';
import 'package:url_launcher/url_launcher.dart';

/// Sección "Reseñas" del detalle: promedio de SunPlus, la reseña propia,
/// las de otros usuarios y las de TMDB.
class ReviewsSection extends ConsumerWidget {
  const ReviewsSection({super.key, required this.movie});

  final Movie movie;

  static const _tmdbPreview = 3;

  Future<void> _write(BuildContext context, WidgetRef ref, Review? mine) async {
    final signedIn = await ensureSignedIn(context, ref, reason: 'Inicia sesión para escribir una reseña');
    if (!signedIn || !context.mounted) return;
    // Al volver del login hay que buscar de nuevo la reseña propia.
    final current = mine ?? _mineIn(await ref.read(communityReviewsProvider(movie.id).future), ref);
    if (!context.mounted) return;
    final changed = await showReviewEditor(context, movie: movie, existing: current);
    if (changed && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Gracias por tu reseña!')));
    }
  }

  static Review? _mineIn(List<Review> reviews, WidgetRef ref) {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return null;
    return reviews.where((r) => r.userId == userId).firstOrNull;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final community = ref.watch(communityReviewsProvider(movie.id));
    final tmdb = ref.watch(tmdbReviewsProvider(movie.id));
    final userId = ref.watch(currentUserIdProvider);
    final text = Theme.of(context).textTheme;

    final reviews = community.value ?? const <Review>[];
    final mine = userId == null ? null : reviews.where((r) => r.userId == userId).firstOrNull;
    final others = [for (final r in reviews) if (r.userId != userId) r];
    final summary = RatingSummary.of(reviews);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Reseñas', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
              if (summary.count > 0) ...[
                StarRating(rating: summary.average),
                const SizedBox(width: 6),
                Text(
                  '${summary.average.toStringAsFixed(1)} · ${summary.count} en SunPlus',
                  style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (mine != null)
            _ReviewCard(review: mine, isMine: true, onEdit: () => _write(context, ref, mine))
          else
            OutlinedButton.icon(
              onPressed: () => _write(context, ref, null),
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('Escribir reseña'),
            ),
          if (community.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ErrorView(
                error: community.error!,
                compact: true,
                onRetry: () => ref.invalidate(communityReviewsProvider(movie.id)),
              ),
            ),
          for (final review in others) _ReviewCard(review: review),
          ...switch (tmdb) {
            AsyncData(:final value) when value.reviews.isNotEmpty => [
              const SizedBox(height: 16),
              Text(
                value.isEnglish ? 'De la comunidad de TMDB (en inglés)' : 'De la comunidad de TMDB',
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              for (final review in value.reviews.take(_tmdbPreview)) _ReviewCard(review: review),
              if (value.totalResults > _tmdbPreview)
                Text(
                  '${value.totalResults - _tmdbPreview} reseñas más en TMDB',
                  style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
            ],
            AsyncData() when reviews.isEmpty => [
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Nadie ha reseñado esta película. ¡Sé el primero!',
                  style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
              ),
            ],
            _ => const <Widget>[],
          },
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review, this.isMine = false, this.onEdit});

  final Review review;
  final bool isMine;
  final VoidCallback? onEdit;

  static const _previewLines = 4;

  void _showFull(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            _Author(review: review),
            const SizedBox(height: 12),
            SelectableText(review.content, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5)),
            if (review.url case final url?) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _open(context, url),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Ver en TMDB'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Future<void> _open(BuildContext context, String url) async {
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir el enlace')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final long = review.content.length > 220 || '\n'.allMatches(review.content).length >= _previewLines;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: isMine ? Border.all(color: AppColors.accent.withValues(alpha: 0.6)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _Author(review: review, isMine: isMine)),
              if (onEdit != null)
                IconButton(tooltip: 'Editar', onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 20)),
            ],
          ),
          if (review.content.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.content,
              maxLines: _previewLines,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(height: 1.45),
            ),
            if (long)
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                onPressed: () => _showFull(context),
                child: const Text('Leer más'),
              ),
          ],
        ],
      ),
    );
  }
}

class _Author extends StatelessWidget {
  const _Author({required this.review, this.isMine = false});

  final Review review;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final initial = review.authorName.isEmpty ? '?' : review.authorName.characters.first.toUpperCase();

    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: isMine ? AppColors.accent : AppColors.surfaceHigh,
          child: review.avatarUrl != null
              ? ClipOval(
                  child: SizedBox.square(
                    dimension: 36,
                    child: AppNetworkImage(
                      url: review.avatarUrl,
                      memCacheWidth: 96,
                      fallbackIcon: Icons.person_rounded,
                    ),
                  ),
                )
              : Text(
                  initial,
                  style: TextStyle(
                    color: isMine ? Colors.black : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isMine ? 'Tu reseña' : review.authorName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              Row(
                children: [
                  if (review.rating case final rating?) ...[
                    StarRating(rating: rating, size: 14),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      timeAgo(review.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
