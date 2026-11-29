import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';

/// Imagen remota con caché, placeholder y fallback cuando no hay URL.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.fallbackIcon = Icons.movie_outlined,
    this.memCacheWidth,
  });

  final String? url;
  final BoxFit fit;
  final IconData fallbackIcon;

  /// Ancho de decodificación en memoria (ahorra RAM en listas largas).
  final int? memCacheWidth;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: AppColors.surfaceHigh,
      child: Center(child: Icon(fallbackIcon, color: AppColors.textMuted, size: 32)),
    );
    final imageUrl = url;
    if (imageUrl == null || imageUrl.isEmpty) return fallback;

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      memCacheWidth: memCacheWidth,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (_, _) => const ColoredBox(color: AppColors.surface),
      errorWidget: (_, _, _) => fallback,
    );
  }
}
