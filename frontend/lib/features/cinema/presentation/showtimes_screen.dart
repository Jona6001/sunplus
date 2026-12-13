import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/cinema/domain/cart.dart';
import 'package:sunplus/features/cinema/domain/showtime.dart';
import 'package:sunplus/features/cinema/presentation/cinema_providers.dart';
import 'package:sunplus/features/cinema/presentation/widgets/cinema_widgets.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';

/// Horarios de una película: se elige el día y la función.
class ShowtimesScreen extends ConsumerStatefulWidget {
  const ShowtimesScreen({super.key, required this.movieId});

  final int movieId;

  @override
  ConsumerState<ShowtimesScreen> createState() => _ShowtimesScreenState();
}

class _ShowtimesScreenState extends ConsumerState<ShowtimesScreen> {
  int _dayIndex = 0;

  void _select(MovieDetail detail, Showtime showtime) {
    ref.read(cartControllerProvider.notifier).selectShowtime(detail.movie, showtime);
    context.push('/checkout/seats');
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(movieDetailProvider(widget.movieId));

    return Scaffold(
      appBar: AppBar(title: const Text('Funciones'), actions: const [CartIconButton(), SizedBox(width: 4)]),
      body: detail.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(movieDetailProvider(widget.movieId))),
        data: (d) {
          final now = DateTime.now();
          final days = ShowtimeGenerator.days(now);
          final shows = ShowtimeGenerator.forDay(widget.movieId, days[_dayIndex], now: now);

          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _MovieHeader(detail: d),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: days.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ChoiceChip(
                    label: Text(formatDayLabel(days[i], now: now)),
                    selected: i == _dayIndex,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _dayIndex = i),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (shows.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: EmptyView(
                    icon: Icons.nightlight_round,
                    title: 'Ya no hay funciones hoy',
                    message: 'Elige otro día para ver los horarios.',
                  ),
                )
              else
                for (final group in _groupShows(shows)) _ShowtimeGroup(shows: group, onSelect: (s) => _select(d, s)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: InfoNote(
                  icon: Icons.sell_outlined,
                  text:
                      'Precio por boleto: ${[for (final f in ShowFormat.values) '${f.label} ${formatMoney(f.price)}'].join(' · ')}. '
                      'Cargo por servicio de ${formatMoney(Cart.serviceFeePerTicket)} por boleto.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Agrupa por formato e idioma (ej. "2D · Doblada"), en orden de formato.
  static List<List<Showtime>> _groupShows(List<Showtime> shows) {
    final groups = <(ShowFormat, ShowLanguage), List<Showtime>>{};
    for (final show in shows) {
      groups.putIfAbsent((show.format, show.language), () => []).add(show);
    }
    final keys = groups.keys.toList()
      ..sort((a, b) => a.$1.index != b.$1.index ? a.$1.index - b.$1.index : a.$2.index - b.$2.index);
    return [for (final key in keys) groups[key]!];
  }
}

class _MovieHeader extends StatelessWidget {
  const _MovieHeader({required this.detail});

  final MovieDetail detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);
    final facts = [
      if (detail.runtime != null) formatRuntime(detail.runtime),
      ...detail.genres.take(2).map((g) => g.name),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Row(
        children: [
          PosterThumb(url: detail.movie.posterUrl, width: 72),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(detail.movie.title, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                if (facts.isNotEmpty) Text(facts.join(' · '), style: muted),
                const SizedBox(height: 4),
                Text(Showtime.cinemaName, style: muted),
                TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                  onPressed: () => context.push('/movie/${detail.movie.id}'),
                  icon: const Icon(Icons.info_outline_rounded, size: 18),
                  label: const Text('Ver detalles'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShowtimeGroup extends StatelessWidget {
  const _ShowtimeGroup({required this.shows, required this.onSelect});

  final List<Showtime> shows;
  final ValueChanged<Showtime> onSelect;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final first = shows.first;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _FormatBadge(format: first.format),
              const SizedBox(width: 8),
              Text(first.language.label, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(formatMoney(first.price), style: text.bodyMedium?.copyWith(color: AppColors.accent)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final show in shows)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(96, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  ),
                  onPressed: () => onSelect(show),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(formatTime(show.startsAt), style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(show.hallLabel, style: text.labelSmall?.copyWith(color: AppColors.textMuted)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormatBadge extends StatelessWidget {
  const _FormatBadge({required this.format});

  final ShowFormat format;

  @override
  Widget build(BuildContext context) {
    final highlight = format != ShowFormat.twoD;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlight ? AppColors.accent : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        format.label,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 12,
          color: highlight ? Colors.black : AppColors.textPrimary,
        ),
      ),
    );
  }
}
