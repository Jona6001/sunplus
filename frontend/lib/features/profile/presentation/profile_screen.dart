import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';
import 'package:sunplus/features/profile/presentation/score_card.dart';

const _appVersion = '1.1.0';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.surfaceHigh,
                child: Icon(Icons.person_rounded, size: 36, color: AppColors.textMuted),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.shortName ?? 'Invitado',
                      style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      user == null ? 'Inicia sesión para guardar tu historial, boletos y reseñas' : user.email,
                      style: muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const ScoreCard(),
          const SizedBox(height: 20),
          if (user == null) ...[
            FilledButton.icon(
              onPressed: () => context.push('/login'),
              icon: const Icon(Icons.login_rounded),
              label: const Text('Iniciar sesión'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: () => context.push('/register'), child: const Text('Crear cuenta')),
          ] else
            OutlinedButton.icon(
              onPressed: () => ref.read(authRepositoryProvider).signOut(),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar sesión'),
            ),
          const SizedBox(height: 16),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.confirmation_number_outlined),
            title: const Text('Mis boletos'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/tickets'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.rate_review_outlined),
            title: const Text('Mis reseñas'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/reviews/mine'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history_rounded),
            title: const Text('Historial'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.go('/history'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('Acerca de SunPlus'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'SunPlus',
              applicationVersion: _appVersion,
              applicationIcon: const Icon(Icons.wb_sunny_rounded, color: AppColors.accent, size: 40),
              children: const [
                Text(
                  'App para descubrir películas, ver tráileres, comprar boletos (pago simulado) '
                  'y llevar tu historial.',
                ),
              ],
            ),
          ),
          const Divider(),
          const SizedBox(height: 16),
          // Atribución obligatoria según los términos de uso de TMDB.
          Text(
            'Este producto usa la API de TMDB, pero no está avalado ni certificado por TMDB.',
            style: muted,
          ),
          const SizedBox(height: 8),
          Text(
            'Películas completas: Blender Foundation, con licencias Creative Commons.',
            style: muted,
          ),
          const SizedBox(height: 8),
          Text('Versión $_appVersion', style: muted),
        ],
      ),
    );
  }
}
