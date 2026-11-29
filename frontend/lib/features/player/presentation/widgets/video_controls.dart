import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:video_player/video_player.dart';

/// Controles del reproductor: play/pausa, ±10 s, barra de progreso y título.
/// Se ocultan solos a los 3 s mientras el video avanza; un toque (o mover el
/// mouse) los muestra.
///
/// Teclado (PC/navegador): Espacio o K = play/pausa · ←/→ = ±10 s · Esc = salir.
class VideoControls extends StatefulWidget {
  const VideoControls({
    super.key,
    required this.controller,
    required this.title,
    required this.onBack,
    this.subtitle,
  });

  final VideoPlayerController controller;
  final String title;
  final String? subtitle;
  final VoidCallback onBack;

  @override
  State<VideoControls> createState() => _VideoControlsState();
}

class _VideoControlsState extends State<VideoControls> {
  static const _hideAfter = Duration(seconds: 3);
  static const _seekStep = Duration(seconds: 10);

  bool _visible = true;
  Timer? _hideTimer;

  /// Valor del slider mientras el usuario arrastra (ms).
  double? _dragMs;

  VideoPlayerController get _video => widget.controller;

  @override
  void initState() {
    super.initState();
    _video.addListener(_onVideoChanged);
    _scheduleHide();
  }

  @override
  void didUpdateWidget(VideoControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onVideoChanged);
      widget.controller.addListener(_onVideoChanged);
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _video.removeListener(_onVideoChanged);
    super.dispose();
  }

  void _onVideoChanged() {
    if (mounted) setState(() {});
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_hideAfter, () {
      if (mounted && _video.value.isPlaying && _dragMs == null) setState(() => _visible = false);
    });
  }

  void _toggleVisibility() {
    setState(() => _visible = !_visible);
    if (_visible) _scheduleHide();
  }

  /// Mostrar al mover el mouse (sin reconstruir en cada movimiento).
  void _wake() {
    if (!_visible) setState(() => _visible = true);
    _scheduleHide();
  }

  /// Ejecuta una acción y mantiene los controles visibles un rato más.
  void _interact(VoidCallback action) {
    action();
    setState(() => _visible = true);
    _scheduleHide();
  }

  void _togglePlay() {
    final value = _video.value;
    if (value.isCompleted) {
      _video
        ..seekTo(Duration.zero)
        ..play();
    } else if (value.isPlaying) {
      _video.pause();
    } else {
      _video.play();
    }
  }

  void _seekBy(Duration delta) {
    final value = _video.value;
    final targetMs = (value.position + delta).inMilliseconds.clamp(0, value.duration.inMilliseconds);
    _video.seekTo(Duration(milliseconds: targetMs));
  }

  @override
  Widget build(BuildContext context) {
    final value = _video.value;
    final text = Theme.of(context).textTheme;
    final maxMs = math.max(value.duration.inMilliseconds.toDouble(), 1.0);
    final sliderMs = (_dragMs ?? value.position.inMilliseconds.toDouble()).clamp(0.0, maxMs);
    final isBuffering = value.isBuffering && !value.isCompleted;

    final playIcon = value.isCompleted
        ? Icons.replay_circle_filled_rounded
        : value.isPlaying
        ? Icons.pause_circle_filled_rounded
        : Icons.play_circle_fill_rounded;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): () => _interact(_togglePlay),
        const SingleActivator(LogicalKeyboardKey.keyK): () => _interact(_togglePlay),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _interact(() => _seekBy(-_seekStep)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _interact(() => _seekBy(_seekStep)),
        const SingleActivator(LogicalKeyboardKey.escape): widget.onBack,
      },
      child: Focus(
        autofocus: true,
        child: MouseRegion(
          cursor: _visible ? SystemMouseCursors.basic : SystemMouseCursors.none,
          onHover: (_) => _wake(),
          child: _buildOverlay(context, value, text, maxMs, sliderMs, isBuffering, playIcon),
        ),
      ),
    );
  }

  Widget _buildOverlay(
    BuildContext context,
    VideoPlayerValue value,
    TextTheme text,
    double maxMs,
    double sliderMs,
    bool isBuffering,
    IconData playIcon,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleVisibility,
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: IgnorePointer(
              ignoring: !_visible,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, 0.25, 0.75, 1],
                    colors: [Color(0xAA000000), Colors.transparent, Colors.transparent, Color(0xAA000000)],
                  ),
                ),
                child: SafeArea(
                  child: IconTheme(
                    data: const IconThemeData(color: Colors.white),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Salir',
                              icon: const Icon(Icons.arrow_back_rounded),
                              onPressed: widget.onBack,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                                  ),
                                  if (widget.subtitle case final subtitle? when subtitle.isNotEmpty)
                                    Text(
                                      subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.labelSmall?.copyWith(color: Colors.white70),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              tooltip: 'Retroceder 10 s',
                              iconSize: 36,
                              icon: const Icon(Icons.replay_10_rounded),
                              onPressed: () => _interact(() => _seekBy(-_seekStep)),
                            ),
                            const SizedBox(width: 40),
                            if (isBuffering)
                              const SizedBox.square(dimension: 72)
                            else
                              IconButton(
                                tooltip: value.isPlaying ? 'Pausar' : 'Reproducir',
                                iconSize: 72,
                                icon: Icon(playIcon),
                                onPressed: () => _interact(_togglePlay),
                              ),
                            const SizedBox(width: 40),
                            IconButton(
                              tooltip: 'Adelantar 10 s',
                              iconSize: 36,
                              icon: const Icon(Icons.forward_10_rounded),
                              onPressed: () => _interact(() => _seekBy(_seekStep)),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Text(
                                formatDuration(Duration(milliseconds: sliderMs.round())),
                                style: const TextStyle(color: Colors.white, fontFeatures: [FontFeature.tabularFigures()]),
                              ),
                              Expanded(
                                child: Slider(
                                  value: sliderMs,
                                  max: maxMs,
                                  onChangeStart: (_) => _hideTimer?.cancel(),
                                  onChanged: (ms) => setState(() => _dragMs = ms),
                                  onChangeEnd: (ms) {
                                    _video.seekTo(Duration(milliseconds: ms.round()));
                                    setState(() => _dragMs = null);
                                    _scheduleHide();
                                  },
                                ),
                              ),
                              Text(
                                formatDuration(value.duration),
                                style: const TextStyle(color: Colors.white, fontFeatures: [FontFeature.tabularFigures()]),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (isBuffering) const IgnorePointer(child: Center(child: CircularProgressIndicator())),
        if (value.hasError)
          const IgnorePointer(
            child: Center(
              child: Text(
                'Error de reproducción. Revisa tu conexión.',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}
