import 'package:intl/intl.dart';

/// Utilidades de fechas normalizadas (sin desplazamiento por zona horaria)
/// y formateo en español.
class AppDateUtils {
  /// Devuelve solo año, mes y día en hora local.
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Convierte una fecha a `YYYY-MM-DD` para columnas `DATE` en Supabase.
  static String toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parsea de forma segura una fecha `YYYY-MM-DD` o ISO-8601 a fecha local sin hora.
  static DateTime parseDateOnly(String raw) {
    final datePart = raw.split('T').first;
    final parts = datePart.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y != null && m != null && d != null) {
        return DateTime(y, m, d);
      }
    }
    final parsed = DateTime.parse(raw).toLocal();
    return dateOnly(parsed);
  }

  /// Lunes de la semana actual (00:00 local).
  static DateTime startOfWeek(DateTime date) {
    final normalized = dateOnly(date);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  /// Domingo de la semana actual (00:00 local).
  static DateTime endOfWeek(DateTime date) =>
      startOfWeek(date).add(const Duration(days: 6));

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Ejemplo: `lun, 30 nov`
  static String formatShortDate(DateTime date) =>
      DateFormat('EEE, d MMM', 'es').format(date);

  /// Ejemplo: `Lunes 30 de noviembre`
  static String formatLongDate(DateTime date) {
    final raw = DateFormat("EEEE d 'de' MMMM", 'es').format(date);
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  /// Ejemplo: `Lun`
  static String formatWeekdayShort(DateTime date) {
    final raw = DateFormat('EEE', 'es').format(date).replaceAll('.', '');
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }
}
