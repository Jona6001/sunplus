import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/network/api_exception.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/history/presentation/history_controller.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';
import 'package:sunplus/features/movies/domain/entities/stream_source.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';
import 'package:sunplus/features/player/presentation/widgets/video_controls.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Reproduce una película completa del catálogo legal.
/// Retoma donde se quedó y guarda el progreso en el historial.
class MoviePlayerScreen extends ConsumerStatefulWidget {
  const MoviePlayerScreen({super.key, required this.movieId});

  final int movieId;

  @override
  ConsumerState<MoviePlayerScreen> createState() => _MoviePlayerScreenState();
}

class _MoviePlayerScreenState extends ConsumerState<MoviePlayerScreen> {
  static const _saveInterval = Duration(seconds: 10);

  late final HistoryController _history;
  VideoPlayerController? _video;
  MovieDetail? _detail;
  Timer? _saveTimer;
  Object? _playbackError;
  int _lastSavedSecond = -1;

  @override
  void initState() {
    super.initState();
    _history = ref.read(historyControllerProvider.notifier);
    _enterFullScreen();
    ref.listenManual<AsyncValue<MovieDetail>>(movieDetailProvider(widget.movieId), (_, next) {
      final detail = next.value;
      if (detail == null || _detail != null) return;
      _detail = detail;
      final stream = detail.stream;
      if (stream != null) _start(stream);
    }, fireImmediately: true);
  }

  Future<void> _start(StreamSource stream) async {
    final video = VideoPlayerController.networkUrl(
      Uri.parse(stream.url),
      formatHint: stream.format == StreamFormat.hls ? VideoFormat.hls : null,
    );
    _video = video;
    try {
      // El historial debe estar cargado para saber dónde retomar.
      final historyReady = ref.read(historyControllerProvider.future);
      await video.initialize();
      await historyReady;
      if (!mounted) return;

      final resumeAt = _history.resumePositionFor(widget.movieId);
      if (resumeAt != null && resumeAt < video.value.duration) await video.seekTo(resumeAt);
      await video.play();
      unawaited(WakelockPlus.enable());
      _saveTimer = Timer.periodic(_saveInterval, (_) => _saveProgress());
    } catch (error) {
      _playbackError = error;
    }
    if (mounted) setState(() {});
  }

  void _saveProgress() {
    final video = _video;
    final detail = _detail;
    if (video == null || detail == null || !video.value.isInitialized) return;

    final position = video.value.position.inSeconds;
    final duration = video.value.duration.inSeconds;
    if (position <= 0 || duration <= 0 || position == _lastSavedSecond) return;
    _lastSavedSecond = position;

    _history.record(
      HistoryEntry(
        movieId: detail.movie.id,
        title: detail.movie.title,
        kind: WatchKind.movie,
        watchedAt: DateTime.now(),
        posterUrl: detail.movie.posterUrl,
        backdropUrl: detail.movie.backdropUrl,
        positionSeconds: position,
        durationSeconds: duration,
      ),
    );
  }

  void _enterFullScreen() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _exitFullScreen() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveProgress();
    _video?.dispose();
    WakelockPlus.disable();
    _exitFullScreen();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(movieDetailProvider(widget.movieId));
    final video = _video;

    final Widget content;
    if (_playbackError != null) {
      content = _PlayerMessage(
        icon: Icons.error_outline_rounded,
        message: 'No se pudo reproducir el video. Revisa tu conexión e intenta de nuevo.',
        onBack: _close,
      );
    } else {
      content = detail.when(
        loading: () => _PlayerMessage(onBack: _close),
        error: (error, _) => _PlayerMessage(
          icon: Icons.cloud_off_rounded,
          message: describeError(error),
          onBack: _close,
        ),
        data: (d) {
          final stream = d.stream;
          if (stream == null) {
            return _PlayerMessage(
              icon: Icons.lock_outline_rounded,
              message: 'Esta película no está disponible completa. Puedes ver su tráiler desde el detalle.',
              onBack: _close,
            );
          }
          if (video == null || !video.value.isInitialized) return _PlayerMessage(onBack: _close);
          return Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: AspectRatio(aspectRatio: video.value.aspectRatio, child: VideoPlayer(video)),
              ),
              VideoControls(controller: video, title: d.movie.title, subtitle: stream.credits, onBack: _close),
            ],
          );
        },
      );
    }

    return Scaffold(backgroundColor: Colors.black, body: content);
  }
}

/// Pantalla negra con botón atrás y un mensaje (o spinner si no hay mensaje).
class _PlayerMessage extends StatelessWidget {
  const _PlayerMessage({required this.onBack, this.icon, this.message});

  final VoidCallback onBack;
  final IconData? icon;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: message == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) Icon(icon, color: Colors.white70, size: 48),
                      const SizedBox(height: 12),
                      Text(message!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
        ),
        SafeArea(
          child: IconButton(
            tooltip: 'Salir',
            color: Colors.white,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: onBack,
          ),
        ),
      ],
    );
  }
}
