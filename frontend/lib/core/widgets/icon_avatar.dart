import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';

/// Ícono en un círculo con el tono de la marca (productos de dulcería,
/// niveles del score).
class IconAvatar extends StatelessWidget {
  const IconAvatar({super.key, required this.icon, this.size = 52});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.accent.withValues(alpha: 0.12),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.28)),
      ),
      child: Icon(icon, size: size * 0.46, color: AppColors.accent),
    );
  }
}
