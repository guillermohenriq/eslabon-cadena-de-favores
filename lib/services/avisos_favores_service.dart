import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/aviso.dart';
import '../models/estado_favor.dart';
import '../models/favor.dart';
import 'favor_service.dart';

/// Vigila en tiempo real los favores donde participa el usuario y genera
/// un [Aviso] cuando OTRA persona cambia algo importante
/// (alguien se ofrece, te eligen, piden confirmar, se completa...).
///
/// Nota: funciona mientras la app está abierta o en segundo plano.
/// Con la app cerrada solo llegan los push enviados desde la consola de
/// Firebase (ver PushService); automatizarlos requeriría Cloud Functions.
class AvisosFavoresService {
  AvisosFavoresService({
    required this.uid,
    required this.alAvisar,
    FavorService? favorService,
  }) : _favorService = favorService ?? FavorService();

  final String uid;
  final void Function(Aviso aviso) alAvisar;
  final FavorService _favorService;

  /// Cuántos favores esperan una acción mía. Incluye lo que pasó mientras
  /// la sesión estaba cerrada, cuando no se pudo mostrar un aviso.
  final ValueNotifier<int> pendientesPedidos = ValueNotifier(0);
  final ValueNotifier<int> pendientesOfrecidos = ValueNotifier(0);

  final List<StreamSubscription<List<Favor>>> _suscripciones = [];

  void iniciar() {
    _vigilar(_favorService.escucharSolicitadosPor(uid), pendientesPedidos);
    _vigilar(_favorService.escucharPostulacionesDe(uid), pendientesOfrecidos);
  }

  void detener() {
    for (final s in _suscripciones) {
      s.cancel();
    }
    _suscripciones.clear();
  }

  void _vigilar(Stream<List<Favor>> favores, ValueNotifier<int> pendientes) {
    Map<String, Favor>? anteriores;
    final suscripcion = favores.listen(
      (lista) {
        pendientes.value = lista.where((f) => f.esperaAccionDe(uid)).length;
        final previos = anteriores;
        anteriores = {for (final f in lista) f.id: f};
        // La primera lectura es el estado inicial: no se avisa nada.
        if (previos == null) return;
        for (final ahora in lista) {
          final antes = previos[ahora.id];
          if (antes == null) continue;
          for (final aviso in detectarCambios(antes, ahora, uid)) {
            alAvisar(aviso);
          }
        }
      },
      // Un error de red no debe cerrar la app; el stream se reintenta solo.
      onError: (_) {},
    );
    _suscripciones.add(suscripcion);
  }

  /// Compara dos versiones de un favor y devuelve los avisos para [uid].
  /// Es una función pura (sin Firebase), por eso se puede probar fácilmente.
  static List<Aviso> detectarCambios(Favor antes, Favor ahora, String uid) {
    // No avisar sobre lo que la propia persona hizo.
    if (ahora.ultimoCambioPor == uid) return const [];

    final avisos = <Aviso>[];
    void avisar(String titulo, String cuerpo) =>
        avisos.add(Aviso(favorId: ahora.id, titulo: titulo, cuerpo: cuerpo));

    final cambioEstado = antes.estado != ahora.estado;

    if (ahora.esSolicitante(uid)) {
      if (ahora.postulantesIds.length > antes.postulantesIds.length) {
        avisar(
          'Nuevo voluntario',
          'Alguien se ofreció para ayudarte con «${ahora.titulo}».',
        );
      }
      if (cambioEstado && ahora.estado == EstadoFavor.enProceso) {
        avisar(
          'Favor en proceso',
          '${ahora.voluntarioNombre} comenzó «${ahora.titulo}».',
        );
      }
      if (!antes.confirmoVoluntario &&
          ahora.confirmoVoluntario &&
          ahora.estado != EstadoFavor.completado) {
        avisar(
          'Confirma el favor',
          '${ahora.voluntarioNombre} indicó que terminó «${ahora.titulo}». Confirma tú también.',
        );
      }
    } else {
      // Perspectiva del voluntario o de quien se ofreció.
      if (cambioEstado && ahora.estado == EstadoFavor.aceptado) {
        if (ahora.esVoluntario(uid)) {
          avisar(
            '¡Te eligieron!',
            '${ahora.solicitanteNombre} te eligió para «${ahora.titulo}».',
          );
        } else {
          avisar(
            'Favor asignado',
            '«${ahora.titulo}» ya tiene voluntario. ¡Gracias por ofrecerte!',
          );
        }
      }
      if (ahora.esVoluntario(uid)) {
        if (cambioEstado && ahora.estado == EstadoFavor.enProceso) {
          avisar(
            'Favor en proceso',
            '${ahora.solicitanteNombre} marcó «${ahora.titulo}» como iniciado.',
          );
        }
        if (!antes.confirmoSolicitante &&
            ahora.confirmoSolicitante &&
            ahora.estado != EstadoFavor.completado) {
          avisar(
            'Confirma el favor',
            '${ahora.solicitanteNombre} indicó que «${ahora.titulo}» terminó. Confirma tú también.',
          );
        }
      }
    }

    if (cambioEstado &&
        ahora.estado == EstadoFavor.completado &&
        ahora.esParticipante(uid)) {
      avisar(
        '¡Favor completado!',
        '«${ahora.titulo}» se completó. Valora la experiencia.',
      );
    }
    return avisos;
  }
}
