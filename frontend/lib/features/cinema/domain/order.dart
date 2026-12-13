import 'package:flutter/foundation.dart';
import 'package:sunplus/features/cinema/domain/seat_map.dart';

/// Una línea de dulcería dentro de una orden (se guarda como JSON).
@immutable
class OrderSnack {
  const OrderSnack({
    required this.id,
    required this.name,
    required this.emoji,
    required this.quantity,
    required this.unitPrice,
  });

  factory OrderSnack.fromJson(Map<String, dynamic> json) => OrderSnack(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    emoji: json['emoji'] as String? ?? '🍿',
    quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    unitPrice: (json['unitPrice'] as num?)?.toInt() ?? 0,
  );

  final String id;
  final String name;
  final String emoji;
  final int quantity;
  final int unitPrice;

  int get subtotal => quantity * unitPrice;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'emoji': emoji,
    'quantity': quantity,
    'unitPrice': unitPrice,
  };
}

/// Compra confirmada (tabla `orders` de Supabase). Puede traer boletos,
/// dulcería o ambos. El pago es simulado.
@immutable
class Order {
  const Order({
    required this.id,
    required this.code,
    required this.createdAt,
    required this.total,
    this.movieId,
    this.movieTitle,
    this.posterUrl,
    this.showtimeId,
    this.startsAt,
    this.format,
    this.language,
    this.hall,
    this.seats = const [],
    this.ticketUnitPrice = 0,
    this.snacks = const [],
    this.serviceFee = 0,
  });

  /// Fila de Supabase (snake_case).
  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'] as String? ?? '',
    code: json['code'] as String? ?? '',
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
    total: (json['total'] as num?)?.toInt() ?? 0,
    movieId: (json['movie_id'] as num?)?.toInt(),
    movieTitle: json['movie_title'] as String?,
    posterUrl: json['poster_url'] as String?,
    showtimeId: json['showtime_id'] as String?,
    startsAt: DateTime.tryParse(json['starts_at'] as String? ?? '')?.toLocal(),
    format: json['format'] as String?,
    language: json['language'] as String?,
    hall: json['hall'] as String?,
    seats: SeatMap.sorted((json['seats'] as List?)?.whereType<String>() ?? const []),
    ticketUnitPrice: (json['ticket_unit_price'] as num?)?.toInt() ?? 0,
    snacks: (json['snacks'] as List?)?.whereType<Map<String, dynamic>>().map(OrderSnack.fromJson).toList() ?? const [],
    serviceFee: (json['service_fee'] as num?)?.toInt() ?? 0,
  );

  /// Tiempo después del inicio en que una función se considera "pasada".
  static const showLength = Duration(hours: 3);

  final String id;

  /// Código corto que se muestra en el boleto y en el QR (ej. SP-7K2Q9M).
  final String code;
  final DateTime createdAt;
  final int total;

  final int? movieId;
  final String? movieTitle;
  final String? posterUrl;
  final String? showtimeId;
  final DateTime? startsAt;
  final String? format;
  final String? language;
  final String? hall;
  final List<String> seats;
  final int ticketUnitPrice;

  final List<OrderSnack> snacks;
  final int serviceFee;

  bool get hasTickets => seats.isNotEmpty && startsAt != null;

  bool get hasSnacks => snacks.isNotEmpty;

  int get ticketsSubtotal => seats.length * ticketUnitPrice;

  int get snacksSubtotal => snacks.fold(0, (sum, s) => sum + s.subtotal);

  int get snackCount => snacks.fold(0, (sum, s) => sum + s.quantity);

  /// La función ya terminó (o es una orden solo de dulcería ya vieja).
  bool isPast(DateTime now) {
    final start = startsAt;
    if (start == null) return now.difference(createdAt) > const Duration(days: 1);
    return now.isAfter(start.add(showLength));
  }

  /// Contenido del código QR que se escanearía en la entrada.
  String get qrData => 'SUNPLUS:$code';
}
