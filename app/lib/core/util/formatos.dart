import 'package:intl/intl.dart';

/// Formatos de fechas y dinero en español de México.
abstract final class Formatos {
  /// "27 de noviembre"
  static String fecha(DateTime fecha) =>
      DateFormat("d 'de' MMMM", 'es_MX').format(fecha);

  /// "Jueves, 27 de noviembre de 2026"
  static String fechaLarga(DateTime fecha) {
    final texto = DateFormat("EEEE, d 'de' MMMM 'de' y", 'es_MX').format(fecha);
    return texto[0].toUpperCase() + texto.substring(1);
  }

  /// "$300" o "$150.50"
  static String dinero(num valor) => NumberFormat.currency(
    locale: 'es_MX',
    symbol: r'$',
    decimalDigits: valor % 1 == 0 ? 0 : 2,
  ).format(valor);

  /// "Hace 5 min", "Hace 3 h", "Ayer", "Hace 4 días" o la fecha.
  static String haceCuanto(DateTime fecha, {DateTime? ahora}) {
    final diferencia = (ahora ?? DateTime.now()).difference(fecha);
    if (diferencia.inMinutes < 1) return 'Hace un momento';
    if (diferencia.inMinutes < 60) return 'Hace ${diferencia.inMinutes} min';
    if (diferencia.inHours < 24) return 'Hace ${diferencia.inHours} h';
    if (diferencia.inDays == 1) return 'Ayer';
    if (diferencia.inDays < 7) return 'Hace ${diferencia.inDays} días';
    return fecha.year == (ahora ?? DateTime.now()).year
        ? Formatos.fecha(fecha)
        : DateFormat("d 'de' MMM 'de' y", 'es_MX').format(fecha);
  }

  /// "2026-11-27": el formato que entiende el servidor y SQLite.
  static String fechaIso(DateTime fecha) =>
      DateFormat('yyyy-MM-dd').format(fecha);

  /// Quita la hora a una fecha (solo deja año, mes y día).
  static DateTime soloDia(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);
}
