import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Ícono de cada producto de la dulcería (por id de `SnackCatalog`).
/// Lucide no tiene hot dog ni nachos: se usan los más cercanos.
const Map<String, IconData> snackIcons = {
  'combo-sol': LucideIcons.sun,
  'combo-pareja': LucideIcons.heart,
  'combo-nachos': LucideIcons.cheese,
  'combo-kids': LucideIcons.lollipop,
  'popcorn-s': LucideIcons.popcorn,
  'popcorn-m': LucideIcons.popcorn,
  'popcorn-l': LucideIcons.popcorn,
  'popcorn-caramel': LucideIcons.popcorn,
  'soda-m': LucideIcons.cupSoda,
  'soda-l': LucideIcons.cupSoda,
  'water': LucideIcons.glassWater,
  'coffee': LucideIcons.coffee,
  'frappe': LucideIcons.cupSoda,
  'nachos': LucideIcons.cheese,
  'hotdog': LucideIcons.sandwich,
  'chocolate': LucideIcons.chocolateBar,
  'gummies': LucideIcons.candy,
  'icecream': LucideIcons.iceCreamCone,
};

/// Ícono genérico de la dulcería (y de productos que ya no están en el menú).
const IconData snackShopIcon = LucideIcons.popcorn;

IconData snackIcon(String snackId) => snackIcons[snackId] ?? snackShopIcon;
