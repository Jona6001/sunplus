import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/widgets/icon_avatar.dart';
import 'package:sunplus/features/cinema/presentation/cinema_providers.dart';
import 'package:sunplus/features/history/presentation/history_controller.dart';
import 'package:sunplus/features/profile/domain/viewer_score.dart';

/// Score calculado con el historial (local o de Supabase) y las compras.
final viewerScoreProvider = Provider<ViewerScore>((ref) {
  final history = ref.watch(historyControllerProvider).value ?? const [];
  final orders = ref.watch(myOrdersProvider).value ?? const [];
  return ViewerScore.from(history: history, orders: orders);
});

/// Ícono de cada nivel del score.
IconData levelIcon(ScoreLevel level) => switch (level) {
  ScoreLevel.spectator => LucideIcons.clapperboard,
  ScoreLevel.fan => LucideIcons.popcorn,
  ScoreLevel.cinephile => LucideIcons.film,
  ScoreLevel.critic => LucideIcons.star,
  ScoreLevel.legend => LucideIcons.trophy,
};

/// Tarjeta del Perfil con el score, el nivel y las estadísticas.
class ScoreCard extends ConsumerWidget {
  const ScoreCard({super.key});

  void _explain(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cómo se calcula?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ganas puntos por todo lo que ves en SunPlus:'),
            const SizedBox(height: 12),
            const _Rule('Cada minuto de película', '+${ViewerScore.pointsPerMinute}'),
            const _Rule('Película terminada', '+${ViewerScore.finishedBonus}'),
            const _Rule('Tráiler visto', '+${ViewerScore.pointsPerTrailer}'),
            const _Rule('Función de cine comprada', '+${ViewerScore.pointsPerShow}'),
            const Divider(height: 24),
            for (final level in ViewerScore.levels)
              _Rule(level.label, '${level.minPoints} pts', icon: levelIcon(level)),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final score = ref.watch(viewerScoreProvider);
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);
    final next = score.nextLevel;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2A10), AppColors.surface],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconAvatar(icon: levelIcon(score.level), size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tu score de espectador', style: muted),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${score.points}',
                            style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: AppColors.accent),
                          ),
                          TextSpan(text: ' pts', style: text.titleMedium?.copyWith(color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    Text(score.level.label, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              IconButton(
                tooltip: '¿Cómo se calcula?',
                onPressed: () => _explain(context),
                icon: const Icon(Icons.help_outline_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: score.progressToNextLevel,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: Colors.white12,
          ),
          const SizedBox(height: 6),
          Text(
            next == null
                ? '¡Llegaste al nivel máximo!'
                : 'Te faltan ${score.pointsToNextLevel} pts para ${next.label}',
            style: muted,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Stat(value: score.moviesFinished, label: 'Películas\nterminadas'),
              _Stat(value: score.minutesWatched, label: 'Minutos\nvistos'),
              _Stat(value: score.trailersWatched, label: 'Tráileres'),
              _Stat(value: score.showsBooked, label: 'Funciones\nde cine'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text('$value', style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          Text(
            label,
            textAlign: TextAlign.center,
            style: text.labelSmall?.copyWith(color: AppColors.textMuted, height: 1.2),
          ),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.label, this.points, {this.icon});

  final String label;
  final String points;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: AppColors.accent),
            const SizedBox(width: 10),
          ],
          Expanded(child: Text(label)),
          Text(points, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accent)),
        ],
      ),
    );
  }
}
