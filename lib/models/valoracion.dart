import 'convertidores.dart';

/// Calificación que una persona deja a la otra al completar un favor.
/// Colección en Firestore: `valoraciones/{favorId}_{autorId}`.
/// El id compuesto garantiza una sola valoración por persona y favor.
class Valoracion {
  const Valoracion({
    required this.id,
    required this.favorId,
    required this.favorTitulo,
    required this.autorId,
    required this.autorNombre,
    required this.destinatarioId,
    required this.estrellas,
    required this.comentario,
    required this.autorFueVoluntario,
    required this.creadoEn,
  });

  final String id;
  final String favorId;
  final String favorTitulo;
  final String autorId;
  final String autorNombre;
  final String destinatarioId;
  final int estrellas; // de 1 a 5
  final String comentario;

  /// true si quien valora fue el voluntario (valora al solicitante).
  final bool autorFueVoluntario;
  final DateTime creadoEn;

  static String idPara(String favorId, String autorId) => '${favorId}_$autorId';

  factory Valoracion.desdeMapa(String id, Map<String, dynamic> mapa) {
    return Valoracion(
      id: id,
      favorId: mapa['favorId'] as String? ?? '',
      favorTitulo: mapa['favorTitulo'] as String? ?? '',
      autorId: mapa['autorId'] as String? ?? '',
      autorNombre: mapa['autorNombre'] as String? ?? 'Anónimo',
      destinatarioId: mapa['destinatarioId'] as String? ?? '',
      estrellas: (mapa['estrellas'] as num?)?.toInt() ?? 0,
      comentario: mapa['comentario'] as String? ?? '',
      autorFueVoluntario: mapa['autorFueVoluntario'] as bool? ?? false,
      creadoEn: fechaDesdeFirestore(mapa['creadoEn']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> aMapa() {
    return {
      'favorId': favorId,
      'favorTitulo': favorTitulo,
      'autorId': autorId,
      'autorNombre': autorNombre,
      'destinatarioId': destinatarioId,
      'estrellas': estrellas,
      'comentario': comentario,
      'autorFueVoluntario': autorFueVoluntario,
    };
  }
}
