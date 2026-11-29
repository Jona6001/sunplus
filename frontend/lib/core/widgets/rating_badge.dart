import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';

/// Calificación de TMDB (0–10) con estrella.
class RatingBadge extends StatelessWidget {
  const RatingBadge({super.key, required this.rating, this.compact = true});

  final double rating;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fontSize = compact ? 11.0 : 13.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: compact ? 2 : 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, color: AppColors.accent, size: fontSize + 3),
            const SizedBox(width: 2),
            Text(
              rating.toStringAsFixed(1),
              style: TextStyle(color: Colors.white, fontSize: fontSize, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
