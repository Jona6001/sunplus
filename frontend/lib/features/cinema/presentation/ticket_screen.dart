import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/cinema/domain/order.dart';
import 'package:sunplus/features/cinema/domain/showtime.dart';
import 'package:sunplus/features/cinema/presentation/cinema_providers.dart';
import 'package:sunplus/features/cinema/presentation/widgets/cinema_widgets.dart';
import 'package:sunplus/features/cinema/presentation/widgets/snack_icons.dart';

/// Boleto digital con código QR (o comprobante de un pedido de dulcería).
class TicketScreen extends ConsumerWidget {
  const TicketScreen({super.key, required this.code, this.initial});

  final String code;

  /// La orden recién comprada (llega por `extra` al terminar el pago).
  final Order? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider);
    final order = initial ?? orders.value?.where((o) => o.code == code).firstOrNull;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: orders.isLoading
            ? const LoadingView()
            : const EmptyView(icon: Icons.confirmation_number_outlined, title: 'No encontramos este boleto'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(order.hasTickets ? 'Tu boleto' : 'Tu pedido')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          if (initial != null) ...[
            const _SuccessBanner(),
            const SizedBox(height: 16),
          ],
          _TicketCard(order: order),
        ],
      ),
    );
  }
}

class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF12361F),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: Color(0xFF4ADE80)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '¡Compra confirmada! También la encuentras en "Mis boletos".',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);

    return Container(
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (order.hasTickets) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PosterThumb(url: order.posterUrl, width: 70),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.movieTitle ?? 'Película',
                        style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(formatShowDateTime(order.startsAt!), style: text.bodyMedium),
                      Text(Showtime.cinemaName, style: muted),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _Fact(label: 'Sala', value: order.hall ?? '—'),
                _Fact(label: 'Formato', value: [order.format, order.language].nonNulls.join(' · ')),
                _Fact(label: 'Boletos', value: '${order.seats.length}'),
              ],
            ),
            const SizedBox(height: 12),
            Text('Asientos', style: muted),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final seat in order.seats)
                  Chip(
                    label: Text(seat, style: const TextStyle(fontWeight: FontWeight.w700)),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppColors.accent.withValues(alpha: 0.18),
                  ),
              ],
            ),
            const Divider(height: 32),
          ],
          Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: QrImageView(data: order.qrData, size: 180, backgroundColor: Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            order.code,
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 3),
          ),
          Text(
            order.hasTickets
                ? 'Muestra este código en la entrada de la sala'
                : 'Muestra este código en la dulcería para recoger tu pedido',
            textAlign: TextAlign.center,
            style: muted,
          ),
          if (order.hasSnacks) ...[
            const Divider(height: 32),
            Text('Dulcería', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            for (final snack in order.snacks)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Icon(snackIcon(snack.id), size: 18, color: AppColors.accent),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${snack.quantity} × ${snack.name}')),
                    Text(formatMoney(snack.subtotal)),
                  ],
                ),
              ),
          ],
          const Divider(height: 32),
          Row(
            children: [
              Expanded(child: Text('Total pagado', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
              Text(formatMoney(order.total), style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 4),
          Text('Pago simulado · comprado el ${formatLongDate(order.createdAt)}', style: muted),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall?.copyWith(color: AppColors.textMuted)),
          Text(value, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
