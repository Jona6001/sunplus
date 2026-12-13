import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/auth/presentation/require_sign_in.dart';
import 'package:sunplus/features/cinema/domain/seat_map.dart';
import 'package:sunplus/features/cinema/presentation/cinema_providers.dart';
import 'package:sunplus/features/cinema/presentation/widgets/cinema_widgets.dart';

enum SeatStatus { available, selected, taken }

/// Mapa de la sala para elegir asientos de la función que está en el carrito.
class SeatSelectionScreen extends ConsumerWidget {
  const SeatSelectionScreen({super.key, this.returnToCheckout = false});

  /// Se abrió desde el resumen de compra: "Listo" regresa ahí.
  final bool returnToCheckout;

  Future<void> _continue(BuildContext context, WidgetRef ref) async {
    if (returnToCheckout) {
      context.pop();
      return;
    }
    final signedIn = await ensureSignedIn(context, ref, reason: 'Inicia sesión para comprar tus boletos');
    if (signedIn && context.mounted) context.push('/dulceria?flow=tickets');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartControllerProvider);
    final showtime = cart.showtime;
    final movie = cart.movie;

    if (showtime == null || movie == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const EmptyView(icon: Icons.event_seat_outlined, title: 'Primero elige una función'),
            FilledButton(onPressed: () => context.go('/cartelera'), child: const Text('Ir a la cartelera')),
          ],
        ),
      );
    }

    final occupied = ref.watch(occupiedSeatsProvider(showtime.id));
    final text = Theme.of(context).textTheme;
    final count = cart.seats.length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(movie.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              '${formatDayLabel(showtime.startsAt)} · ${formatTime(showtime.startsAt)} · '
              '${showtime.hallLabel} · ${showtime.format.label} ${showtime.language.shortLabel}',
              style: text.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
      body: occupied.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(occupiedSeatsProvider(showtime.id))),
        data: (taken) => _SeatPicker(taken: taken, selected: cart.seats.toSet()),
      ),
      bottomNavigationBar: BottomActionBar(
        title: count == 0
            ? 'Elige tus asientos'
            : '$count ${count == 1 ? 'boleto' : 'boletos'} · ${formatMoney(cart.ticketsSubtotal)}',
        subtitle: count == 0 ? 'Hasta ${SeatMap.maxSeatsPerOrder} por compra' : cart.seats.join(', '),
        actionLabel: returnToCheckout ? 'Listo' : 'Continuar',
        onAction: count == 0 ? null : () => _continue(context, ref),
      ),
    );
  }
}

class _SeatPicker extends ConsumerWidget {
  const _SeatPicker({required this.taken, required this.selected});

  final Set<String> taken;
  final Set<String> selected;

  void _toggle(BuildContext context, WidgetRef ref, String seat) {
    final accepted = ref.read(cartControllerProvider.notifier).toggleSeat(seat);
    if (!accepted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Puedes elegir hasta ${SeatMap.maxSeatsPerOrder} asientos por compra')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 12 asientos + 2 pasillos + 2 columnas con la letra de la fila.
        const aisle = 0.7;
        const units = SeatMap.seatsPerRow + 2 * aisle + 2;
        final size = ((constraints.maxWidth - 24) / units).clamp(20.0, 38.0);

        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 20),
          children: [
            _ScreenIndicator(width: size * SeatMap.seatsPerRow),
            const SizedBox(height: 28),
            for (final row in SeatMap.rows)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RowLabel(row: row, size: size),
                  for (var n = 1; n <= SeatMap.seatsPerRow; n++) ...[
                    _SeatTile(
                      seat: SeatMap.code(row, n),
                      number: n,
                      size: size,
                      status: _statusOf(SeatMap.code(row, n)),
                      onTap: () => _toggle(context, ref, SeatMap.code(row, n)),
                    ),
                    if (SeatMap.aisleAfter.contains(n)) SizedBox(width: size * aisle),
                  ],
                  _RowLabel(row: row, size: size),
                ],
              ),
            const SizedBox(height: 24),
            const _Legend(),
          ],
        );
      },
    );
  }

  SeatStatus _statusOf(String seat) {
    if (selected.contains(seat)) return SeatStatus.selected;
    if (taken.contains(seat)) return SeatStatus.taken;
    return SeatStatus.available;
  }
}

class _ScreenIndicator extends StatelessWidget {
  const _ScreenIndicator({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: width,
          height: 6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            gradient: const LinearGradient(colors: [Colors.transparent, AppColors.accent, Colors.transparent]),
            boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.45), blurRadius: 18, spreadRadius: 1)],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'PANTALLA',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textMuted, letterSpacing: 6),
        ),
      ],
    );
  }
}

class _RowLabel extends StatelessWidget {
  const _RowLabel({required this.row, required this.size});

  final String row;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      child: Text(
        row,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.textMuted, fontSize: size * 0.4, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({
    required this.seat,
    required this.number,
    required this.size,
    required this.status,
    required this.onTap,
  });

  final String seat;
  final int number;
  final double size;
  final SeatStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accessible = SeatMap.accessible.contains(seat);
    final (color, foreground) = switch (status) {
      SeatStatus.available => (AppColors.surfaceHigh, AppColors.textMuted),
      SeatStatus.selected => (AppColors.accent, Colors.black),
      SeatStatus.taken => (const Color(0xFF1B1B22), const Color(0xFF4A4852)),
    };
    final radius = BorderRadius.vertical(top: Radius.circular(size * 0.32), bottom: Radius.circular(size * 0.12));

    final Widget? content = switch (status) {
      SeatStatus.taken => Icon(Icons.close_rounded, size: size * 0.45, color: foreground),
      _ when accessible => Icon(Icons.accessible_rounded, size: size * 0.55, color: foreground),
      SeatStatus.selected => Text(
        '$number',
        style: TextStyle(color: foreground, fontSize: size * 0.36, fontWeight: FontWeight.w800),
      ),
      SeatStatus.available => null,
    };

    return Semantics(
      button: status != SeatStatus.taken,
      label: 'Asiento $seat, ${switch (status) {
        SeatStatus.available => 'disponible',
        SeatStatus.selected => 'seleccionado',
        SeatStatus.taken => 'ocupado',
      }}',
      child: SizedBox.square(
        dimension: size,
        child: Padding(
          padding: EdgeInsets.all(size * 0.08),
          child: Material(
            color: color,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: status == SeatStatus.taken ? null : onTap,
              child: Center(child: content),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, String label, {IconData? icon}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
          child: icon == null ? null : Icon(icon, size: 13, color: AppColors.textMuted),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 8,
      children: [
        item(AppColors.surfaceHigh, 'Disponible'),
        item(AppColors.accent, 'Tu selección'),
        item(const Color(0xFF1B1B22), 'Ocupado', icon: Icons.close_rounded),
        item(AppColors.surfaceHigh, 'Silla de ruedas', icon: Icons.accessible_rounded),
      ],
    );
  }
}
