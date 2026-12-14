import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/icon_avatar.dart';
import 'package:sunplus/features/cinema/domain/snack.dart';
import 'package:sunplus/features/cinema/presentation/cinema_providers.dart';
import 'package:sunplus/features/cinema/presentation/widgets/cinema_widgets.dart';
import 'package:sunplus/features/cinema/presentation/widgets/snack_icons.dart';

enum SnackShopMode {
  /// Desde la Cartelera: pedido de dulcería (con o sin boletos).
  standalone,

  /// Paso opcional después de elegir asientos.
  ticketFlow,

  /// "Editar" desde el resumen de compra: "Listo" regresa.
  editFromCheckout,
}

/// Menú de la dulcería con carrito.
class SnackShopScreen extends ConsumerWidget {
  const SnackShopScreen({super.key, this.mode = SnackShopMode.standalone});

  final SnackShopMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartControllerProvider);
    final count = cart.snackCount;

    final actionLabel = switch (mode) {
      SnackShopMode.ticketFlow => count == 0 ? 'Omitir' : 'Continuar',
      SnackShopMode.editFromCheckout => 'Listo',
      SnackShopMode.standalone => 'Ver carrito',
    };

    void next() => mode == SnackShopMode.editFromCheckout ? context.pop() : context.push('/checkout');

    return DefaultTabController(
      length: SnackCategory.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dulcería'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final c in SnackCategory.values) Tab(text: c.label)],
          ),
        ),
        body: TabBarView(
          children: [
            for (final category in SnackCategory.values)
              ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 12),
                itemCount: SnackCatalog.inCategory(category).length,
                separatorBuilder: (_, _) => const Divider(indent: 84, height: 1),
                itemBuilder: (_, i) => _SnackTile(snack: SnackCatalog.inCategory(category)[i]),
              ),
          ],
        ),
        bottomNavigationBar: BottomActionBar(
          title: count == 0
              ? 'Tu dulcería está vacía'
              : '$count ${count == 1 ? 'producto' : 'productos'} · ${formatMoney(cart.snacksSubtotal)}',
          subtitle: mode == SnackShopMode.ticketFlow ? 'Opcional · lo recoges en el cine con tu código' : null,
          actionLabel: actionLabel,
          onAction: mode == SnackShopMode.standalone && cart.isEmpty ? null : next,
        ),
      ),
    );
  }
}

class _SnackTile extends ConsumerWidget {
  const _SnackTile({required this.snack});

  final Snack snack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(cartControllerProvider.select((c) => c.quantityOf(snack.id)));
    final controller = ref.read(cartControllerProvider.notifier);
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          IconAvatar(icon: snackIcon(snack.id)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(snack.name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                if (snack.description.isNotEmpty)
                  Text(snack.description, style: text.bodySmall?.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: 2),
                Text(formatMoney(snack.price), style: text.bodyMedium?.copyWith(color: AppColors.accent)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (quantity == 0)
            FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => controller.setSnackQuantity(snack.id, 1),
              child: const Text('Agregar'),
            )
          else
            QuantityStepper(
              quantity: quantity,
              onChanged: (q) => controller.setSnackQuantity(snack.id, q),
            ),
        ],
      ),
    );
  }
}

/// − cantidad + (con 1, el botón "−" quita el producto).
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.quantity, required this.onChanged});

  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: quantity == 1 ? 'Quitar' : 'Uno menos',
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(quantity - 1),
          icon: Icon(quantity == 1 ? Icons.delete_outline_rounded : Icons.remove_rounded, size: 20),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Uno más',
          visualDensity: VisualDensity.compact,
          onPressed: quantity >= 20 ? null : () => onChanged(quantity + 1),
          icon: const Icon(Icons.add_rounded, size: 20),
        ),
      ],
    );
  }
}
