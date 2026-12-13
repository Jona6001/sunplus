import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';

/// Estrellas de solo lectura (admite medias estrellas: 3.5 → ★★★⯨☆).
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.rating, this.size = 16});

  /// 0 a 5.
  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star_rounded
                : (rating >= i - 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded),
            size: size,
            color: AppColors.accent,
          ),
      ],
    );
  }
}

/// Selector de 1 a 5 estrellas.
class StarRatingInput extends StatelessWidget {
  const StarRatingInput({super.key, required this.value, required this.onChanged, this.size = 40});

  /// 0 = sin elegir.
  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  static const labels = ['', 'Mala', 'Regular', 'Buena', 'Muy buena', '¡Excelente!'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i ${i == 1 ? 'estrella' : 'estrellas'}',
                iconSize: size,
                onPressed: () => onChanged(i),
                icon: Icon(
                  value >= i ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: value >= i ? AppColors.accent : AppColors.textMuted,
                ),
              ),
          ],
        ),
        Text(
          value == 0 ? 'Toca las estrellas para calificar' : labels[value],
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
