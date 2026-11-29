import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/history/presentation/history_controller.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player/youtube_player.dart';

/// Reproduce el tráiler de YouTube de una película y lo registra en el historial.
class TrailerPlayerScreen extends ConsumerStatefulWidget {
  const TrailerPlayerScreen({super.key, required this.movieId});

  final int movieId;

  @override
  ConsumerState<TrailerPlayerScreen> createState() => _TrailerPlayerScreenState();
}

class _TrailerPlayerScreenState extends ConsumerState<TrailerPlayerScreen> {
  late final HistoryController _history;
  YoutubePlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _history = ref.read(historyControllerProvider.notifier);
    // Crea el reproductor en cuanto el detalle (con el tráiler) esté disponible.
    ref.listenManual<AsyncValue<MovieDetail>>(movieDetailProvider(widget.movieId), (_, next) {
      final detail = next.value;
      if (detail != null && _controller == null) _setUp(detail);
    }, fireImmediately: true);
  }

  void _setUp(MovieDetail detail) {
    final trailer = detail.trailer;
    if (trailer == null) return;

    _controller = YoutubePlayerController.fromVideoId(
      videoId: trailer.key,
      autoPlay: true,
      params: const YoutubePlayerParams(
        interfaceLanguage: 'es',
        captionLanguage: 'es',
        strictRelatedVideos: true,
      ),
    );

    // Después del frame: no se debe modificar estado global durante el build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _history.record(
        HistoryEntry(
          movieId: detail.movie.id,
          title: detail.movie.title,
          kind: WatchKind.trailer,
          watchedAt: DateTime.now(),
          posterUrl: detail.movie.posterUrl,
          backdropUrl: detail.movie.backdropUrl,
        ),
      );
    });
  }

  Future<void> _openInYoutube(Trailer trailer) async {
    _controller?.pauseVideo();
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(trailer.url), mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir YouTube')));
    }
  }

  @override
  void dispose() {
    _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(movieDetailProvider(widget.movieId));

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: const Text('Tráiler')),
      body: detail.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(movieDetailProvider(widget.movieId))),
        data: (d) {
          final trailer = d.trailer;
          final controller = _controller;
          if (trailer == null || controller == null) {
            return const EmptyView(icon: Icons.videocam_off_outlined, title: 'Esta película no tiene tráiler');
          }
          final text = Theme.of(context).textTheme;
          return ListView(
            children: [
              YoutubePlayer(controller: controller),
              YoutubeValueBuilder(
                controller: controller,
                buildWhen: (a, b) => a.hasError != b.hasError || a.loadError != b.loadError,
                builder: (context, value) => value.hasError || value.loadError != null
                    ? const _EmbedBlockedNotice()
                    : const SizedBox.shrink(),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(d.movie.title, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(trailer.name, style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () => _openInYoutube(trailer),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Abrir en YouTube'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EmbedBlockedNotice extends StatelessWidget {
  const _EmbedBlockedNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.accent),
          SizedBox(width: 10),
          Expanded(
            child: Text('YouTube no permite reproducir este video dentro de la app. Ábrelo en YouTube.'),
          ),
        ],
      ),
    );
  }
}
