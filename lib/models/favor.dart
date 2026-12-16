import '../utils/formato.dart';
import 'categoria_favor.dart';
import 'convertidores.dart';
import 'estado_favor.dart';

/// Entidad principal de la app: una solicitud de ayuda.
/// Colección en Firestore: `favores/{id}`.
class Favor {
  const Favor({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.categoria,
    required this.zona,
    required this.tiempoEstimadoMin,
    required this.estado,
    required this.solicitanteId,
    required this.solicitanteNombre,
    required this.creadoEn,
    this.precio = 0,
    this.voluntarioId,
    this.voluntarioNombre,
    this.postulantesIds = const [],
    this.confirmoSolicitante = false,
    this.confirmoVoluntario = false,
    this.valoroSolicitante = false,
    this.valoroVoluntario = false,
    this.completadoEn,
    this.ultimoCambioPor,
  });

  final String id;
  final String titulo;
  final String descripcion;
  final CategoriaFavor categoria;
  final String zona;
  final int tiempoEstimadoMin;
  final EstadoFavor estado;

  /// Lo que ofrece quien pide el favor, en lempiras. 0 significa gratis.
  /// Es un acuerdo entre las personas: la app no procesa pagos.
  final int precio;

  final String solicitanteId;
  final String solicitanteNombre;

  /// Voluntario elegido por el solicitante (null mientras no se elige).
  final String? voluntarioId;
  final String? voluntarioNombre;

  /// IDs de todas las personas que se ofrecieron a ayudar.
  final List<String> postulantesIds;

  /// Cada persona confirma por separado que el favor terminó.
  final bool confirmoSolicitante;
  final bool confirmoVoluntario;

  /// Indica si cada persona ya dejó su valoración.
  final bool valoroSolicitante;
  final bool valoroVoluntario;

  final DateTime creadoEn;
  final DateTime? completadoEn;

  /// uid de quien hizo el último cambio. Sirve para no notificar a una
  /// persona sobre las acciones que ella misma realizó.
  final String? ultimoCambioPor;

  // ---------- Ayudas para la interfaz ----------

  bool esSolicitante(String uid) => solicitanteId == uid;
  bool esVoluntario(String uid) => voluntarioId == uid;
  bool esParticipante(String uid) => esSolicitante(uid) || esVoluntario(uid);
  bool yaSePostulo(String uid) => postulantesIds.contains(uid);

  /// ¿Esta persona ya confirmó que el favor se completó?
  bool yaConfirmo(String uid) {
    if (esSolicitante(uid)) return confirmoSolicitante;
    if (esVoluntario(uid)) return confirmoVoluntario;
    return false;
  }

  /// Nombre de la otra persona del favor (quien pidió o quien ayuda).
  String nombreDeLaOtra(String uid) => esSolicitante(uid)
      ? voluntarioNombre ?? 'el voluntario'
      : solicitanteNombre;

  /// La otra persona ya confirmó que terminó y solo falta [uid].
  bool faltaMiConfirmacion(String uid) =>
      estado == EstadoFavor.enProceso &&
      esParticipante(uid) &&
      !yaConfirmo(uid) &&
      (confirmoSolicitante || confirmoVoluntario);

  /// ¿La otra persona está esperando algo de [uid]?
  /// Se usa para el contador de "Mis favores".
  bool esperaAccionDe(String uid) {
    return switch (estado) {
      EstadoFavor.solicitado => esSolicitante(uid) && postulantesIds.isNotEmpty,
      EstadoFavor.aceptado => esVoluntario(uid),
      EstadoFavor.enProceso => faltaMiConfirmacion(uid),
      EstadoFavor.completado => false,
    };
  }

  /// ¿Esta persona ya valoró la experiencia?
  bool yaValoro(String uid) {
    if (esSolicitante(uid)) return valoroSolicitante;
    if (esVoluntario(uid)) return valoroVoluntario;
    return false;
  }

  /// Ejemplo: 45 -> "45 min", 90 -> "1 h 30 min".
  String get tiempoLegible {
    final horas = tiempoEstimadoMin ~/ 60;
    final minutos = tiempoEstimadoMin % 60;
    if (horas == 0) return '$minutos min';
    if (minutos == 0) return '$horas h';
    return '$horas h $minutos min';
  }

  /// Ejemplo: 0 -> "Gratis", 150 -> "L 150".
  String get precioLegible => Formato.precio(precio);

  // ---------- Conversión con Firestore ----------

  factory Favor.desdeMapa(String id, Map<String, dynamic> mapa) {
    return Favor(
      id: id,
      titulo: mapa['titulo'] as String? ?? '',
      descripcion: mapa['descripcion'] as String? ?? '',
      categoria: CategoriaFavor.desdeNombre(mapa['categoria'] as String?),
      zona: mapa['zona'] as String? ?? '',
      tiempoEstimadoMin: (mapa['tiempoEstimadoMin'] as num?)?.toInt() ?? 0,
      estado: EstadoFavor.desdeNombre(mapa['estado'] as String?),
      // Los favores publicados antes de existir el precio son gratis.
      precio: (mapa['precio'] as num?)?.toInt() ?? 0,
      solicitanteId: mapa['solicitanteId'] as String? ?? '',
      solicitanteNombre: mapa['solicitanteNombre'] as String? ?? 'Anónimo',
      voluntarioId: mapa['voluntarioId'] as String?,
      voluntarioNombre: mapa['voluntarioNombre'] as String?,
      postulantesIds: List<String>.from(mapa['postulantesIds'] ?? const []),
      confirmoSolicitante: mapa['confirmoSolicitante'] as bool? ?? false,
      confirmoVoluntario: mapa['confirmoVoluntario'] as bool? ?? false,
      valoroSolicitante: mapa['valoroSolicitante'] as bool? ?? false,
      valoroVoluntario: mapa['valoroVoluntario'] as bool? ?? false,
      // Si la fecha aún no llega del servidor usamos la hora local.
      creadoEn: fechaDesdeFirestore(mapa['creadoEn']) ?? DateTime.now(),
      completadoEn: fechaDesdeFirestore(mapa['completadoEn']),
      ultimoCambioPor: mapa['ultimoCambioPor'] as String?,
    );
  }

  /// Datos que se guardan al crear el favor.
  /// Las fechas las asigna el servicio con la hora del servidor.
  Map<String, dynamic> aMapa() {
    return {
      'titulo': titulo,
      'descripcion': descripcion,
      'categoria': categoria.name,
      'zona': zona,
      'tiempoEstimadoMin': tiempoEstimadoMin,
      'estado': estado.name,
      'precio': precio,
      'solicitanteId': solicitanteId,
      'solicitanteNombre': solicitanteNombre,
      'voluntarioId': voluntarioId,
      'voluntarioNombre': voluntarioNombre,
      'postulantesIds': postulantesIds,
      'confirmoSolicitante': confirmoSolicitante,
      'confirmoVoluntario': confirmoVoluntario,
      'valoroSolicitante': valoroSolicitante,
      'valoroVoluntario': valoroVoluntario,
      'ultimoCambioPor': solicitanteId,
    };
  }

  Favor copyWith({
    String? titulo,
    String? descripcion,
    CategoriaFavor? categoria,
    String? zona,
    int? tiempoEstimadoMin,
    int? precio,
  }) {
    return Favor(
      id: id,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      categoria: categoria ?? this.categoria,
      zona: zona ?? this.zona,
      tiempoEstimadoMin: tiempoEstimadoMin ?? this.tiempoEstimadoMin,
      estado: estado,
      precio: precio ?? this.precio,
      solicitanteId: solicitanteId,
      solicitanteNombre: solicitanteNombre,
      voluntarioId: voluntarioId,
      voluntarioNombre: voluntarioNombre,
      postulantesIds: postulantesIds,
      confirmoSolicitante: confirmoSolicitante,
      confirmoVoluntario: confirmoVoluntario,
      valoroSolicitante: valoroSolicitante,
      valoroVoluntario: valoroVoluntario,
      creadoEn: creadoEn,
      completadoEn: completadoEn,
      ultimoCambioPor: ultimoCambioPor,
    );
  }
}
