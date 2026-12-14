import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/auth/presentation/require_sign_in.dart';
import 'package:sunplus/features/cinema/domain/cart.dart';
import 'package:sunplus/features/cinema/domain/cinema_repository.dart';
import 'package:sunplus/features/cinema/presentation/cinema_providers.dart';
import 'package:sunplus/features/cinema/presentation/widgets/cinema_widgets.dart';
import 'package:sunplus/features/cinema/presentation/widgets/snack_icons.dart';

/// Resumen y confirmación de la compra (pago simulado).
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  bool _placing = false;

  Future<void> _pay() async {
    final signedIn = await ensureSignedIn(context, ref, reason: 'Inicia sesión para completar tu compra');
    if (!signedIn || !mounted) return;

    final cart = ref.read(cartControllerProvider);
    setState(() => _placing = true);
    try {
      final order = await ref.read(cinemaRepositoryProvider).placeOrder(cart);
      ref.read(cartControllerProvider.notifier).clear();
      ref.invalidate(myOrdersProvider);
      if (order.showtimeId case final id?) ref.invalidate(occupiedSeatsProvider(id));
      if (!mounted) return;
      final router = GoRouter.of(context)..go('/cartelera');
      router.push('/tickets/${order.code}', extra: order);
    } on PurchaseException catch (e) {
      if (!mounted) return;
      if (e.seatsTaken && cart.showtime != null) {
        await _handleSeatsTaken(cart);
      } else {
        _showMessage(e.message);
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  /// Quita del carrito los asientos que alguien más compró y pide elegir otros.
  Future<void> _handleSeatsTaken(Cart cart) async {
    final showtimeId = cart.showtime!.id;
    ref.invalidate(occupiedSeatsProvider(showtimeId));
    final Set<String> occupied;
    try {
      occupied = await ref.read(occupiedSeatsProvider(showtimeId).future);
    } catch (_) {
      _showMessage('Algunos asientos ya no están disponibles. Elige otros.');
      return;
    }
    final lost = cart.seats.where(occupied.contains).toList();
    ref.read(cartControllerProvider.notifier).removeSeats(lost);
    if (!mounted) return;

    final pick = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.event_seat_outlined),
        title: const Text('Asientos ocupados'),
        content: Text(
          lost.isEmpty
              ? 'Alguien acaba de comprar uno de tus asientos. Elige otros.'
              : 'Alguien acaba de comprar ${lost.join(', ')}. Elige otros asientos.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cerrar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Elegir asientos')),
        ],
      ),
    );
    if ((pick ?? false) && mounted) context.push('/checkout/seats?return=checkout');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartControllerProvider);

    if (cart.isEmpty && !cart.hasShowtime) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tu compra')),
        body: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const EmptyView(
              icon: Icons.shopping_bag_outlined,
              title: 'Tu carrito está vacío',
              message: 'Elige una función en la cartelera o agrega algo de la dulcería.',
            ),
            FilledButton(onPressed: () => context.go('/cartelera'), child: const Text('Ir a la cartelera')),
          ],
        ),
      );
    }

    final needsSeats = cart.hasShowtime && cart.seats.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Tu compra')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (cart.hasShowtime) ...[
            _TicketsSection(cart: cart),
            const SizedBox(height: 16),
          ],
          _SnacksSection(cart: cart),
          const SizedBox(height: 16),
          _Summary(cart: cart),
          const SizedBox(height: 16),
          const InfoNote(
            icon: Icons.info_outline_rounded,
            text: 'Pago simulado: es una demostración. No se cobra nada ni se piden datos de tarjeta.',
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        title: 'Total ${formatMoney(cart.total)}',
        subtitle: needsSeats ? 'Elige tus asientos para continuar' : 'Pago simulado',
        actionLabel: 'Pagar',
        loading: _placing,
        onAction: needsSeats || cart.isEmpty ? null : _pay,
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: 4),
          Padding(padding: const EdgeInsets.only(right: 8), child: child),
        ],
      ),
    );
  }
}

class _TicketsSection extends ConsumerWidget {
  const _TicketsSection({required this.cart});

  final Cart cart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showtime = cart.showtime!;
    final movie = cart.movie!;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);

    return _Section(
      title: 'Boletos',
      action: TextButton(
        onPressed: () => ref.read(cartControllerProvider.notifier).clearTickets(),
        child: const Text('Quitar'),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PosterThumb(url: movie.posterUrl, width: 64),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(movie.title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(formatShowDateTime(showtime.startsAt), style: muted),
                Text(
                  '${showtime.hallLabel} · ${showtime.format.label} · ${showtime.language.label}',
                  style: muted,
                ),
                const SizedBox(height: 8),
                if (cart.seats.isEmpty)
                  Text('Sin asientos', style: text.bodyMedium?.copyWith(color: AppColors.danger))
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final seat in cart.seats)
                        Chip(
                          label: Text(seat),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: AppColors.accent.withValues(alpha: 0.18),
                        ),
                    ],
                  ),
                TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => context.push('/checkout/seats?return=checkout'),
                  icon: const Icon(Icons.event_seat_outlined, size: 18),
                  label: Text(cart.seats.isEmpty ? 'Elegir asientos' : 'Cambiar asientos'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SnacksSection extends StatelessWidget {
  const _SnacksSection({required this.cart});

  final Cart cart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final lines = cart.snackLines;

    return _Section(
      title: 'Dulcería',
      action: TextButton(
        onPressed: () => context.push('/dulceria?return=checkout'),
        child: Text(lines.isEmpty ? 'Agregar' : 'Editar'),
      ),
      child: lines.isEmpty
          ? Text('Sin productos', style: text.bodyMedium?.copyWith(color: AppColors.textMuted))
          : Column(
              children: [
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(snackIcon(line.id), size: 20, color: AppColors.accent),
                        const SizedBox(width: 10),
                        Expanded(child: Text('${line.quantity} × ${line.name}')),
                        Text(formatMoney(line.subtotal)),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.cart});

  final Cart cart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    Widget line(String label, int amount, {bool bold = false}) {
      final style = bold ? text.titleMedium?.copyWith(fontWeight: FontWeight.w800) : text.bodyMedium;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            Text(formatMoney(amount), style: style),
          ],
        ),
      );
    }

    return _Section(
      title: 'Resumen',
      child: Column(
        children: [
          if (cart.hasTickets)
            line('Boletos (${cart.seats.length} × ${formatMoney(cart.showtime!.price)})', cart.ticketsSubtotal),
          if (cart.snackCount > 0) line('Dulcería (${cart.snackCount})', cart.snacksSubtotal),
          if (cart.serviceFee > 0) line('Cargo por servicio', cart.serviceFee),
          const Divider(height: 20),
          line('Total', cart.total, bold: true),
        ],
      ),
    );
  }
}
