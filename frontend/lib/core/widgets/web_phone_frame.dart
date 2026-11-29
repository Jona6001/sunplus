import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// En el navegador de una PC muestra la app con ancho de teléfono, centrada,
/// porque está diseñada para móvil. El reproductor de películas usa toda la
/// ventana.
///
/// La estructura de widgets es siempre la misma (solo cambian tamaños) para
/// que el Navigator no se reconstruya y no se pierda la navegación.
class WebPhoneFrame extends StatefulWidget {
  const WebPhoneFrame({super.key, required this.router, required this.child});

  static const phoneWidth = 440.0;

  final GoRouter router;
  final Widget child;

  @override
  State<WebPhoneFrame> createState() => _WebPhoneFrameState();
}

class _WebPhoneFrameState extends State<WebPhoneFrame> {
  /// Por debajo de este ancho de ventana la app ocupa todo (celular, ventana angosta).
  static const _minWindowForFrame = 640.0;

  /// Rutas que usan toda la ventana.
  static const _fullWindowRoutes = {'/movie/:id/watch'};

  bool _fullWindow = false;

  @override
  void initState() {
    super.initState();
    _fullWindow = _isFullWindowRoute();
    widget.router.routerDelegate.addListener(_onRouteChanged);
  }

  @override
  void didUpdateWidget(WebPhoneFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.router != widget.router) {
      oldWidget.router.routerDelegate.removeListener(_onRouteChanged);
      widget.router.routerDelegate.addListener(_onRouteChanged);
      _fullWindow = _isFullWindowRoute();
    }
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  bool _isFullWindowRoute() {
    final delegate = widget.router.routerDelegate;
    if (delegate.currentConfiguration.isEmpty) return false;
    return _fullWindowRoutes.contains(delegate.state.fullPath);
  }

  void _onRouteChanged() {
    final fullWindow = _isFullWindowRoute();
    if (fullWindow == _fullWindow) return;

    void apply() {
      if (mounted) setState(() => _fullWindow = fullWindow);
    }

    // go_router avisa a veces en pleno build (ruta inicial): se aplica en el
    // siguiente frame para no marcar un ancestro como sucio durante el build.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => apply());
    } else {
      apply();
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final framed = !_fullWindow && media.size.width >= _minWindowForFrame;
    final width = framed ? WebPhoneFrame.phoneWidth : media.size.width;

    return ColoredBox(
      color: const Color(0xFF050507),
      child: Align(
        child: SizedBox(
          width: width,
          height: media.size.height,
          child: MediaQuery(
            data: media.copyWith(size: Size(width, media.size.height)),
            child: ClipRect(child: widget.child),
          ),
        ),
      ),
    );
  }
}
