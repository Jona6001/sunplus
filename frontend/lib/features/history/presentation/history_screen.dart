import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/app_network_image.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/history/presentation/history_controller.dart';

enum _Filter {
  all('Todo'),
  movies('Películas'),
  trailers('Tráileres');

  const _Filter(this.label);
  final String label;

  bool matches(HistoryEntry e) => switch (this) {
    _Filter.all => true,
    _Filter.movies => e.kind == WatchKind.movie,
    _Filter.trailers => e.kind == WatchKind.trailer,
  };
}

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  _Filter _filter = _Filter.all;

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar todo el historial?'),
        content: const Text('Se eliminarán las películas y tráileres vistos, incluido tu progreso.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Borrar')),
        ],
      ),
    );
    if (confirmed ?? false) await ref.read(historyControllerProvider.notifier).clear();
  }

  void _remove(HistoryEntry entry) {
    final controller = ref.read(historyControllerProvider.notifier)..remove(entry);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${entry.title}" eliminado del historial'),
          action: SnackBarAction(label: 'Deshacer', onPressed: () => controller.record(entry)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyControllerProvider);
    final hasEntries = history.value?.isNotEmpty ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial'),
        actions: [
          if (hasEntries)
            IconButton(
              tooltip: 'Borrar historial',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _confirmClear,
            ),
        ],
      ),
      body: history.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(historyControllerProvider)),
        data: (entries) {
          if (entries.isEmpty) {
            return const EmptyView(
              icon: Icons.history_rounded,
              title: 'Aún no has visto nada',
              message: 'Las películas y tráileres que veas aparecerán aquí.',
            );
          }
          final visible = entries.where(_filter.matches).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: SegmentedButton<_Filter>(
                  showSelectedIcon: false,
                  segments: [for (final f in _Filter.values) ButtonSegment(value: f, label: Text(f.label))],
                  selected: {_filter},
                  onSelectionChanged: (s) => setState(() => _filter = s.first),
                ),
              ),
              if (ref.watch(currentUserIdProvider) == null) const _LocalStorageNotice(),
              Expanded(
                child: visible.isEmpty
                    ? EmptyView(icon: Icons.filter_alt_off_outlined, title: 'Nada en "${_filter.label}"')
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 4),
                        itemBuilder: (_, i) {
                          final entry = visible[i];
                          return Dismissible(
                            key: ValueKey(entry.id),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => _remove(entry),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              color: AppColors.danger.withValues(alpha: 0.85),
                              child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                            ),
                            child: _HistoryTile(entry: entry),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Aviso para invitados: su historial vive solo en el dispositivo.
class _LocalStorageNotice extends StatelessWidget {
  const _LocalStorageNotice();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          const Icon(Icons.phone_android_rounded, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Guardado en este dispositivo. Se sincronizará cuando inicies sesión.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final HistoryEntry entry;

  String get _detail {
    if (entry.kind == WatchKind.trailer) return 'Tráiler';
    if (entry.isFinished) return 'Película · Vista';
    final position = formatDuration(Duration(seconds: entry.positionSeconds));
    final total = formatDuration(Duration(seconds: entry.durationSeconds));
    return 'Película · $position de $total';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push(
        entry.canResume ? '/movie/${entry.movieId}/watch' : '/movie/${entry.movieId}',
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 128,
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppNetworkImage(url: entry.backdropUrl ?? entry.posterUrl, memCacheWidth: 300),
                      Center(
                        child: Icon(
                          entry.kind == WatchKind.trailer ? Icons.smart_display_rounded : Icons.play_arrow_rounded,
                          color: Colors.white70,
                          size: 30,
                        ),
                      ),
                      if (entry.kind == WatchKind.movie)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: LinearProgressIndicator(
                            value: entry.progress,
                            minHeight: 3,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(_detail, style: text.bodySmall?.copyWith(color: AppColors.textMuted)),
                  Text(timeAgo(entry.watchedAt), style: text.bodySmall?.copyWith(color: AppColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
