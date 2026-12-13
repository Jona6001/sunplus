import 'package:intl/intl.dart';

/// 135 → "2 h 15 min"
String formatRuntime(int? minutes) {
  if (minutes == null || minutes <= 0) return '';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h $m min';
}

/// Duración de video: "1:02:05" o "02:05".
String formatDuration(Duration duration) {
  final d = duration.isNegative ? Duration.zero : duration;
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = d.inHours;
  final minutes = two(d.inMinutes.remainder(60));
  final seconds = two(d.inSeconds.remainder(60));
  return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
}

/// "26 de noviembre de 2026". Requiere `initializeDateFormatting('es')` (en main).
String formatLongDate(DateTime date) => DateFormat("d 'de' MMMM 'de' y", 'es').format(date);

final _money = NumberFormat.currency(locale: 'es_MX', symbol: r'$', decimalDigits: 0);

/// 1234 → "$1,234" (pesos, sin centavos).
String formatMoney(int pesos) => _money.format(pesos);

/// "7:10 p. m."
String formatTime(DateTime time) => DateFormat('h:mm a', 'es').format(time.toLocal());

/// "Hoy", "Mañana" o "sáb 19 dic".
String formatDayLabel(DateTime day, {DateTime? now}) {
  final today = _dateOnly(now ?? DateTime.now());
  final diff = _dateOnly(day.toLocal()).difference(today).inDays;
  if (diff == 0) return 'Hoy';
  if (diff == 1) return 'Mañana';
  return DateFormat('EEE d MMM', 'es').format(day.toLocal()).replaceAll('.', '');
}

/// "sábado 19 de diciembre · 7:10 p. m."
String formatShowDateTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  return "${DateFormat("EEEE d 'de' MMMM", 'es').format(local)} · ${formatTime(local)}";
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Fecha relativa para el historial: "hace 5 min", "ayer", "hace 3 días"...
String timeAgo(DateTime date, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(date);
  if (diff.inMinutes < 1) return 'hace un momento';
  if (diff.inHours < 1) return 'hace ${diff.inMinutes} min';
  if (diff.inDays < 1) return 'hace ${diff.inHours} h';
  if (diff.inDays == 1) return 'ayer';
  if (diff.inDays < 7) return 'hace ${diff.inDays} días';
  return formatLongDate(date);
}
