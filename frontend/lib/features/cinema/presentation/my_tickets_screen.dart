import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/core/widgets/icon_avatar.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';
import 'package:sunplus/features/cinema/domain/order.dart';
import 'package:sunplus/features/cinema/presentation/cinema_providers.dart';
import 'package:sunplus/features/cinema/presentation/widgets/cinema_widgets.dart';
import 'package:sunplus/features/cinema/presentation/widgets/snack_icons.dart';

/// Boletos y pedidos de dulcería del usuario.
class MyTicketsScreen extends ConsumerWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mis boletos')),
      body: user == null
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const EmptyView(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Inicia sesión para ver tus boletos',
                  message: 'Tus compras se guardan en tu cuenta.',
                ),
                FilledButton(onPressed: () => context.push('/login'), child: const Text('Iniciar sesión')),
              ],
            )
          : ref
                .watch(myOrdersProvider)
                .when(
                  loading: () => const LoadingView(),
                  error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(myOrdersProvider)),
                  data: (orders) => orders.isEmpty
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const EmptyView(
                              icon: Icons.confirmation_number_outlined,
                              title: 'Aún no tienes boletos',
                              message: 'Elige una película en la Cartelera y aparta tus asientos.',
                            ),
                            FilledButton(
                              onPressed: () => context.go('/cartelera'),
                              child: const Text('Ir a la cartelera'),
                            ),
                          ],
                        )
                      : _OrdersList(orders: orders, onRefresh: () => ref.refresh(myOrdersProvider.future)),
                ),
    );
  }
}

class _OrdersList extends StatelessWidget {
  const _OrdersList({required this.orders, required this.onRefresh});

  final List<Order> orders;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming = orders.where((o) => o.hasTickets && !o.isPast(now)).toList()
      ..sort((a, b) => a.startsAt!.compareTo(b.startsAt!));
    final rest = orders.where((o) => !upcoming.contains(o)).toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (upcoming.isNotEmpty) ...[
            const _Header('Próximas funciones'),
            for (final order in upcoming) _OrderTile(order: order),
          ],
          if (rest.isNotEmpty) ...[
            const _Header('Compras anteriores y dulcería'),
            for (final order in rest) _OrderTile(order: order),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);
    final start = order.startsAt;

    return InkWell(
      onTap: () => context.push('/tickets/${order.code}', extra: order),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            if (order.hasTickets)
              PosterThumb(url: order.posterUrl, width: 48)
            else
              const IconAvatar(icon: snackShopIcon, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.hasTickets ? (order.movieTitle ?? 'Película') : 'Pedido de dulcería',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (order.hasTickets && start != null) ...[
                    Text('${formatDayLabel(start)} · ${formatTime(start)} · ${order.hall ?? ''}', style: muted),
                    Text(
                      '${order.seats.length} ${order.seats.length == 1 ? 'boleto' : 'boletos'}: ${order.seats.join(', ')}'
                      '${order.hasSnacks ? ' · + dulcería' : ''}',
                      style: muted,
                    ),
                  ] else
                    Text('${order.snackCount} productos · ${formatMoney(order.total)}', style: muted),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Icon(Icons.qr_code_2_rounded, color: AppColors.accent),
                Text(order.code, style: text.labelSmall?.copyWith(color: AppColors.textMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
