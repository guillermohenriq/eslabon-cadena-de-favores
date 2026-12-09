import 'convertidores.dart';

/// Una persona que se ofrece para realizar un favor.
/// Subcolección en Firestore: `favores/{favorId}/ofertas/{voluntarioId}`.
/// Usar el uid como id del documento impide ofrecerse dos veces.
class Oferta {
  const Oferta({
    required this.voluntarioId,
    required this.voluntarioNombre,
    required this.mensaje,
    required this.creadoEn,
    this.favoresRealizados = 0,
    this.promedioEstrellas = 0,
  });

  final String voluntarioId;
  final String voluntarioNombre;
  final String mensaje;
  final DateTime creadoEn;

  /// Reputación del voluntario al momento de ofrecerse,
  /// para que el solicitante pueda elegir con más información.
  final int favoresRealizados;
  final double promedioEstrellas;

  factory Oferta.desdeMapa(String id, Map<String, dynamic> mapa) {
    return Oferta(
      voluntarioId: id,
      voluntarioNombre: mapa['voluntarioNombre'] as String? ?? 'Voluntario',
      mensaje: mapa['mensaje'] as String? ?? '',
      creadoEn: fechaDesdeFirestore(mapa['creadoEn']) ?? DateTime.now(),
      favoresRealizados: (mapa['favoresRealizados'] as num?)?.toInt() ?? 0,
      promedioEstrellas: (mapa['promedioEstrellas'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> aMapa() {
    return {
      'voluntarioNombre': voluntarioNombre,
      'mensaje': mensaje,
      'favoresRealizados': favoresRealizados,
      'promedioEstrellas': promedioEstrellas,
    };
  }
}
