import 'package:flutter/foundation.dart';

enum SnackCategory {
  combos('Combos'),
  popcorn('Palomitas'),
  drinks('Bebidas'),
  sweets('Dulces y snacks');

  const SnackCategory(this.label);
  final String label;
}

/// Producto de la dulcería. Precio en pesos (MXN), sin centavos.
@immutable
class Snack {
  const Snack({
    required this.id,
    required this.name,
    required this.price,
    required this.emoji,
    required this.category,
    this.description = '',
  });

  final String id;
  final String name;
  final int price;
  final String emoji;
  final SnackCategory category;
  final String description;
}

/// Menú fijo de la dulcería de SunPlus Cinema.
abstract final class SnackCatalog {
  static const items = [
    Snack(
      id: 'combo-sol',
      name: 'Combo Sol',
      description: 'Palomitas grandes + 2 refrescos grandes',
      price: 199,
      emoji: '🍿',
      category: SnackCategory.combos,
    ),
    Snack(
      id: 'combo-pareja',
      name: 'Combo Pareja',
      description: 'Palomitas jumbo + 2 refrescos grandes + 1 dulce',
      price: 239,
      emoji: '💑',
      category: SnackCategory.combos,
    ),
    Snack(
      id: 'combo-nachos',
      name: 'Combo Nachos',
      description: 'Nachos con queso + refresco grande',
      price: 139,
      emoji: '🧀',
      category: SnackCategory.combos,
    ),
    Snack(
      id: 'combo-kids',
      name: 'Combo Kids',
      description: 'Palomitas chicas + jugo + gomitas',
      price: 119,
      emoji: '🧃',
      category: SnackCategory.combos,
    ),
    Snack(id: 'popcorn-s', name: 'Palomitas chicas', price: 65, emoji: '🍿', category: SnackCategory.popcorn),
    Snack(id: 'popcorn-m', name: 'Palomitas medianas', price: 79, emoji: '🍿', category: SnackCategory.popcorn),
    Snack(id: 'popcorn-l', name: 'Palomitas grandes', price: 95, emoji: '🍿', category: SnackCategory.popcorn),
    Snack(
      id: 'popcorn-caramel',
      name: 'Palomitas de caramelo',
      description: 'Grandes, con caramelo',
      price: 109,
      emoji: '🍯',
      category: SnackCategory.popcorn,
    ),
    Snack(id: 'soda-m', name: 'Refresco mediano', price: 55, emoji: '🥤', category: SnackCategory.drinks),
    Snack(id: 'soda-l', name: 'Refresco grande', price: 65, emoji: '🥤', category: SnackCategory.drinks),
    Snack(id: 'water', name: 'Agua natural', price: 35, emoji: '💧', category: SnackCategory.drinks),
    Snack(id: 'coffee', name: 'Café americano', price: 45, emoji: '☕', category: SnackCategory.drinks),
    Snack(id: 'frappe', name: 'Frappé', price: 75, emoji: '🧋', category: SnackCategory.drinks),
    Snack(id: 'nachos', name: 'Nachos con queso', price: 85, emoji: '🧀', category: SnackCategory.sweets),
    Snack(id: 'hotdog', name: 'Hot dog', price: 79, emoji: '🌭', category: SnackCategory.sweets),
    Snack(id: 'chocolate', name: 'Chocolate', price: 35, emoji: '🍫', category: SnackCategory.sweets),
    Snack(id: 'gummies', name: 'Gomitas', price: 39, emoji: '🍬', category: SnackCategory.sweets),
    Snack(id: 'icecream', name: 'Helado', price: 59, emoji: '🍦', category: SnackCategory.sweets),
  ];

  static final Map<String, Snack> _byId = {for (final s in items) s.id: s};

  static Snack? byId(String id) => _byId[id];

  static List<Snack> inCategory(SnackCategory category) => items.where((s) => s.category == category).toList();
}
