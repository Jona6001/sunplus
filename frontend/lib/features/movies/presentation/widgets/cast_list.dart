import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/widgets/app_network_image.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';

/// Reparto principal en fila horizontal.
class CastList extends StatelessWidget {
  const CastList({super.key, required this.cast});

  final List<CastMember> cast;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: cast.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final member = cast[i];
          return SizedBox(
            width: 84,
            child: Column(
              children: [
                ClipOval(
                  child: SizedBox.square(
                    dimension: 72,
                    child: AppNetworkImage(
                      url: member.profileUrl,
                      fallbackIcon: Icons.person_rounded,
                      memCacheWidth: 185,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  member.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium,
                ),
                Text(
                  member.character,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelSmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
