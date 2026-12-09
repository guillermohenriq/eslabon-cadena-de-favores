import 'convertidores.dart';

/// Perfil público de una persona registrada.
/// Colección en Firestore: `usuarios/{uid}` (el id es el uid de Auth).
class Usuario {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.email,
    required this.zona,
    this.creadoEn,
  });

  final String id;
  final String nombre;
  final String email;
  final String zona;
  final DateTime? creadoEn;

  String get iniciales => inicialesDe(nombre);

  /// "Ana María López" -> "AL"
  static String inicialesDe(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes.first[0] + partes.last[0]).toUpperCase();
  }

  factory Usuario.desdeMapa(String id, Map<String, dynamic> mapa) {
    return Usuario(
      id: id,
      nombre: mapa['nombre'] as String? ?? 'Sin nombre',
      email: mapa['email'] as String? ?? '',
      zona: mapa['zona'] as String? ?? '',
      creadoEn: fechaDesdeFirestore(mapa['creadoEn']),
    );
  }

  Map<String, dynamic> aMapa() {
    return {'nombre': nombre, 'email': email, 'zona': zona};
  }
}
