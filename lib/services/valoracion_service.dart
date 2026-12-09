import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/estado_favor.dart';
import '../models/favor.dart';
import '../models/reputacion.dart';
import '../models/usuario.dart';
import '../models/valoracion.dart';
import 'servicio_excepcion.dart';

/// Valoraciones entre solicitante y voluntario, y cálculo de reputación.
class ValoracionService {
  ValoracionService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _valoraciones =>
      _db.collection('valoraciones');

  /// Guarda la valoración y marca en el favor que esta persona ya valoró.
  Future<void> valorar({
    required String favorId,
    required Usuario autor,
    required int estrellas,
    required String comentario,
  }) {
    if (estrellas < 1 || estrellas > 5) {
      throw const ServicioExcepcion('Elige de 1 a 5 estrellas.');
    }
    return ejecutarRemoto(
      () => _db.runTransaction((tx) async {
        final favorRef = _db.collection('favores').doc(favorId);
        final doc = await tx.get(favorRef);
        final datos = doc.data();
        if (datos == null) {
          throw const ServicioExcepcion('Este favor ya no existe.');
        }
        final favor = Favor.desdeMapa(doc.id, datos);
        if (favor.estado != EstadoFavor.completado) {
          throw const ServicioExcepcion(
            'Solo puedes valorar cuando el favor está completado.',
          );
        }
        if (!favor.esParticipante(autor.id)) {
          throw const ServicioExcepcion('No participaste en este favor.');
        }
        if (favor.yaValoro(autor.id)) {
          throw const ServicioExcepcion('Ya valoraste este favor.');
        }

        final soyVoluntario = favor.esVoluntario(autor.id);
        final valoracion = Valoracion(
          id: Valoracion.idPara(favor.id, autor.id),
          favorId: favor.id,
          favorTitulo: favor.titulo,
          autorId: autor.id,
          autorNombre: autor.nombre,
          // El voluntario valora al solicitante y viceversa.
          destinatarioId: soyVoluntario
              ? favor.solicitanteId
              : favor.voluntarioId!,
          estrellas: estrellas,
          comentario: comentario.trim(),
          autorFueVoluntario: soyVoluntario,
          creadoEn: DateTime.now(),
        );

        tx.set(_valoraciones.doc(valoracion.id), {
          ...valoracion.aMapa(),
          'creadoEn': FieldValue.serverTimestamp(),
        });
        tx.update(favorRef, {
          soyVoluntario ? 'valoroVoluntario' : 'valoroSolicitante': true,
          'ultimoCambioPor': autor.id,
        });
      }),
    );
  }

  /// Valoraciones que recibió una persona, de la más reciente a la más antigua.
  Stream<List<Valoracion>> escucharRecibidas(String uid) {
    return _valoraciones
        .where('destinatarioId', isEqualTo: uid)
        .snapshots()
        .map(_aListaOrdenada);
  }

  /// Valoraciones hechas dentro de un favor (máximo dos).
  Stream<List<Valoracion>> escucharDeFavor(String favorId) {
    return _valoraciones
        .where('favorId', isEqualTo: favorId)
        .snapshots()
        .map(_aListaOrdenada);
  }

  /// Calcula la reputación actual de una persona (lectura única).
  Future<Reputacion> obtenerReputacion(String uid) {
    return ejecutarRemoto(() async {
      final realizados = await _db
          .collection('favores')
          .where('voluntarioId', isEqualTo: uid)
          .get();
      final completados = realizados.docs
          .where((d) => d.data()['estado'] == EstadoFavor.completado.name)
          .length;
      final recibidas = await _valoraciones
          .where('destinatarioId', isEqualTo: uid)
          .get();
      return Reputacion.calcular(
        favoresRealizados: completados,
        valoraciones: recibidas.docs
            .map((d) => Valoracion.desdeMapa(d.id, d.data()))
            .toList(),
      );
    });
  }

  List<Valoracion> _aListaOrdenada(QuerySnapshot<Map<String, dynamic>> s) {
    return s.docs.map((d) => Valoracion.desdeMapa(d.id, d.data())).toList()
      ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
  }
}
