import 'package:intl/intl.dart';

/// Funciones para mostrar fechas de forma amigable.
class Formato {
  Formato._();

  /// "hace 5 min", "hace 3 h", "ayer", "hace 4 días" o "12 dic 2026".
  static String fechaRelativa(DateTime fecha, {DateTime? ahora}) {
    final referencia = ahora ?? DateTime.now();
    final diferencia = referencia.difference(fecha);
    if (diferencia.inMinutes < 1) return 'justo ahora';
    if (diferencia.inMinutes < 60) return 'hace ${diferencia.inMinutes} min';
    if (diferencia.inHours < 24) return 'hace ${diferencia.inHours} h';
    if (diferencia.inDays == 1) return 'ayer';
    if (diferencia.inDays < 7) return 'hace ${diferencia.inDays} días';
    return fechaCorta(fecha);
  }

  /// "12 dic 2026"
  static String fechaCorta(DateTime fecha) {
    return DateFormat('d MMM y', 'es').format(fecha);
  }

  /// "diciembre de 2026"
  static String mesYAnio(DateTime fecha) {
    return DateFormat("MMMM 'de' y", 'es').format(fecha);
  }

  /// Minúsculas y sin tildes, para que "Matemáticas" coincida con "matematicas".
  static String normalizar(String texto) {
    const conTilde = 'áéíóúüñ';
    const sinTilde = 'aeiouun';
    final buffer = StringBuffer();
    for (final letra in texto.toLowerCase().split('')) {
      final i = conTilde.indexOf(letra);
      buffer.write(i == -1 ? letra : sinTilde[i]);
    }
    return buffer.toString().trim();
  }
}
