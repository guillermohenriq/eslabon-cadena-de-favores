import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/estado_favor.dart';
import '../models/favor.dart';
import '../models/oferta.dart';
import '../models/reputacion.dart';
import '../models/usuario.dart';
import 'servicio_excepcion.dart';

/// CRUD de favores y las acciones que cambian su estado.
///
/// Las acciones que dependen del estado actual (ofrecerse, elegir,
/// confirmar...) usan transacciones: Firestore lee el favor y escribe
/// los cambios en un solo paso, así dos personas no pueden pisarse.
class FavorService {
  FavorService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _favores =>
      _db.collection('favores');

  // ---------------------------------------------------------------
  // Consultas (Read)
  // ---------------------------------------------------------------

  /// Todos los favores, del más reciente al más antiguo.
  /// Los filtros de búsqueda se aplican en la pantalla.
  Stream<List<Favor>> escucharTodos() {
    return _favores
        .orderBy('creadoEn', descending: true)
        .limit(200)
        .snapshots()
        .map(_aLista);
  }

  /// Favores que pidió esta persona.
  Stream<List<Favor>> escucharSolicitadosPor(String uid) {
    return _favores
        .where('solicitanteId', isEqualTo: uid)
        .snapshots()
        .map((s) => _ordenarRecientes(_aLista(s)));
  }

  /// Favores en los que esta persona se ofreció como voluntaria.
  Stream<List<Favor>> escucharPostulacionesDe(String uid) {
    return _favores
        .where('postulantesIds', arrayContains: uid)
        .snapshots()
        .map((s) => _ordenarRecientes(_aLista(s)));
  }

  /// Favores que esta persona completó como voluntaria.
  Stream<List<Favor>> escucharRealizadosPor(String uid) {
    return _favores
        .where('voluntarioId', isEqualTo: uid)
        .snapshots()
        .map(
          (s) =>
              _aLista(s)
                  .where((f) => f.estado == EstadoFavor.completado)
                  .toList()
                ..sort(
                  (a, b) => (b.completadoEn ?? b.creadoEn).compareTo(
                    a.completadoEn ?? a.creadoEn,
                  ),
                ),
        );
  }

  Stream<Favor?> escucharFavor(String favorId) {
    return _favores.doc(favorId).snapshots().map((doc) {
      final datos = doc.data();
      return datos == null ? null : Favor.desdeMapa(doc.id, datos);
    });
  }

  Stream<List<Oferta>> escucharOfertas(String favorId) {
    return _favores
        .doc(favorId)
        .collection('ofertas')
        .snapshots()
        .map(
          (s) =>
              s.docs.map((d) => Oferta.desdeMapa(d.id, d.data())).toList()
                ..sort((a, b) => a.creadoEn.compareTo(b.creadoEn)),
        );
  }

  // ---------------------------------------------------------------
  // Crear, actualizar y eliminar (Create / Update / Delete)
  // ---------------------------------------------------------------

  /// Guarda un favor nuevo y devuelve su id.
  Future<String> crearFavor(Favor favor) async {
    final ref = _favores.doc();
    await ejecutarRemoto(
      () => ref.set({
        ...favor.aMapa(),
        'creadoEn': FieldValue.serverTimestamp(),
        'actualizadoEn': FieldValue.serverTimestamp(),
      }),
    );
    return ref.id;
  }

  /// Edita los datos del favor. Solo se permite mientras esté "solicitado".
  Future<void> actualizarFavor(Favor favor) {
    return ejecutarRemoto(
      () => _db.runTransaction((tx) async {
        final ref = _favores.doc(favor.id);
        final actual = await _leerFavor(tx, ref);
        if (!actual.estado.esEditable) {
          throw const ServicioExcepcion(
            'Ya no puedes editar este favor porque eligiste un voluntario.',
          );
        }
        tx.update(ref, {
          'titulo': favor.titulo,
          'descripcion': favor.descripcion,
          'categoria': favor.categoria.name,
          'zona': favor.zona,
          'tiempoEstimadoMin': favor.tiempoEstimadoMin,
          'precio': favor.precio,
          'ultimoCambioPor': favor.solicitanteId,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      }),
    );
  }

  /// Elimina el favor y sus ofertas. Solo mientras esté "solicitado".
  Future<void> eliminarFavor(String favorId) {
    return ejecutarRemoto(() async {
      final ref = _favores.doc(favorId);
      final doc = await ref.get();
      final datos = doc.data();
      if (datos == null) return;
      if (!Favor.desdeMapa(doc.id, datos).estado.esEditable) {
        throw const ServicioExcepcion(
          'No puedes eliminar un favor que ya tiene voluntario.',
        );
      }
      // Firestore no borra subcolecciones automáticamente.
      final ofertas = await ref.collection('ofertas').get();
      final lote = _db.batch();
      for (final oferta in ofertas.docs) {
        lote.delete(oferta.reference);
      }
      lote.delete(ref);
      await lote.commit();
    });
  }

  // ---------------------------------------------------------------
  // Flujo del favor
  // ---------------------------------------------------------------

  /// Un voluntario se ofrece para realizar el favor.
  Future<void> ofrecerAyuda({
    required String favorId,
    required Usuario voluntario,
    required String mensaje,
    required Reputacion reputacion,
  }) {
    return ejecutarRemoto(
      () => _db.runTransaction((tx) async {
        final ref = _favores.doc(favorId);
        final favor = await _leerFavor(tx, ref);
        if (favor.esSolicitante(voluntario.id)) {
          throw const ServicioExcepcion(
            'No puedes ofrecerte para tu propio favor.',
          );
        }
        if (!favor.estado.aceptaVoluntarios) {
          throw const ServicioExcepcion(
            'Este favor ya tiene un voluntario asignado.',
          );
        }
        if (favor.yaSePostulo(voluntario.id)) {
          throw const ServicioExcepcion('Ya te ofreciste para este favor.');
        }
        final oferta = Oferta(
          voluntarioId: voluntario.id,
          voluntarioNombre: voluntario.nombre,
          mensaje: mensaje.trim(),
          creadoEn: DateTime.now(),
          favoresRealizados: reputacion.favoresRealizados,
          promedioEstrellas: reputacion.promedioEstrellas,
        );
        tx.set(ref.collection('ofertas').doc(voluntario.id), {
          ...oferta.aMapa(),
          'creadoEn': FieldValue.serverTimestamp(),
        });
        tx.update(ref, {
          'postulantesIds': FieldValue.arrayUnion([voluntario.id]),
          'ultimoCambioPor': voluntario.id,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      }),
    );
  }

  /// El voluntario retira su oferta antes de ser elegido.
  Future<void> retirarOferta({
    required String favorId,
    required String voluntarioId,
  }) {
    return ejecutarRemoto(
      () => _db.runTransaction((tx) async {
        final ref = _favores.doc(favorId);
        final favor = await _leerFavor(tx, ref);
        if (!favor.estado.aceptaVoluntarios) {
          throw const ServicioExcepcion(
            'Ya no puedes retirarte: el solicitante eligió un voluntario.',
          );
        }
        tx.delete(ref.collection('ofertas').doc(voluntarioId));
        tx.update(ref, {
          'postulantesIds': FieldValue.arrayRemove([voluntarioId]),
          'ultimoCambioPor': voluntarioId,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      }),
    );
  }

  /// El solicitante elige a uno de los voluntarios disponibles.
  Future<void> elegirVoluntario({
    required String favorId,
    required String solicitanteId,
    required Oferta oferta,
  }) {
    return ejecutarRemoto(
      () => _db.runTransaction((tx) async {
        final ref = _favores.doc(favorId);
        final favor = await _leerFavor(tx, ref);
        if (!favor.esSolicitante(solicitanteId)) {
          throw const ServicioExcepcion(
            'Solo quien pidió el favor puede elegir al voluntario.',
          );
        }
        if (!favor.estado.aceptaVoluntarios) {
          throw const ServicioExcepcion('Ya elegiste un voluntario.');
        }
        if (!favor.yaSePostulo(oferta.voluntarioId)) {
          throw const ServicioExcepcion('Esta persona retiró su oferta.');
        }
        tx.update(ref, {
          'voluntarioId': oferta.voluntarioId,
          'voluntarioNombre': oferta.voluntarioNombre,
          'estado': EstadoFavor.aceptado.name,
          'ultimoCambioPor': solicitanteId,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      }),
    );
  }

  /// Cualquiera de los dos participantes indica que el favor comenzó.
  Future<void> iniciarFavor({required String favorId, required String uid}) {
    return ejecutarRemoto(
      () => _db.runTransaction((tx) async {
        final ref = _favores.doc(favorId);
        final favor = await _leerFavor(tx, ref);
        if (!favor.esParticipante(uid)) {
          throw const ServicioExcepcion('No participas en este favor.');
        }
        if (favor.estado != EstadoFavor.aceptado) {
          throw const ServicioExcepcion('El favor no está listo para iniciar.');
        }
        tx.update(ref, {
          'estado': EstadoFavor.enProceso.name,
          'ultimoCambioPor': uid,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      }),
    );
  }

  /// Cada participante confirma por separado. Cuando confirman los dos,
  /// el favor pasa a "completado". Devuelve true si quedó completado.
  Future<bool> confirmarCompletado({
    required String favorId,
    required String uid,
  }) {
    return ejecutarRemoto(
      () => _db.runTransaction((tx) async {
        final ref = _favores.doc(favorId);
        final favor = await _leerFavor(tx, ref);
        if (!favor.esParticipante(uid)) {
          throw const ServicioExcepcion('No participas en este favor.');
        }
        if (favor.estado != EstadoFavor.enProceso) {
          throw const ServicioExcepcion(
            'Solo se puede confirmar un favor que está en proceso.',
          );
        }
        final soySolicitante = favor.esSolicitante(uid);
        final otroConfirmo = soySolicitante
            ? favor.confirmoVoluntario
            : favor.confirmoSolicitante;

        final cambios = <String, dynamic>{
          soySolicitante ? 'confirmoSolicitante' : 'confirmoVoluntario': true,
          'ultimoCambioPor': uid,
          'actualizadoEn': FieldValue.serverTimestamp(),
        };
        if (otroConfirmo) {
          cambios['estado'] = EstadoFavor.completado.name;
          cambios['completadoEn'] = FieldValue.serverTimestamp();
        }
        tx.update(ref, cambios);
        return otroConfirmo;
      }),
    );
  }

  // ---------------------------------------------------------------
  // Utilidades privadas
  // ---------------------------------------------------------------

  Future<Favor> _leerFavor(
    Transaction tx,
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    final doc = await tx.get(ref);
    final datos = doc.data();
    if (datos == null) {
      throw const ServicioExcepcion('Este favor ya no existe.');
    }
    return Favor.desdeMapa(doc.id, datos);
  }

  List<Favor> _aLista(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return snapshot.docs.map((d) => Favor.desdeMapa(d.id, d.data())).toList();
  }

  List<Favor> _ordenarRecientes(List<Favor> favores) {
    return favores..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
  }
}
