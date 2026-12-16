import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/models/categoria_favor.dart';
import 'package:proyecto_final/models/estado_favor.dart';
import 'package:proyecto_final/models/favor.dart';
import 'package:proyecto_final/models/reputacion.dart';
import 'package:proyecto_final/models/usuario.dart';
import 'package:proyecto_final/models/valoracion.dart';

Favor favorDePrueba({
  EstadoFavor estado = EstadoFavor.solicitado,
  int minutos = 90,
  String? voluntarioId,
  bool confirmoSolicitante = false,
  bool confirmoVoluntario = false,
}) {
  return Favor(
    id: 'f1',
    titulo: 'Pasear a Toby',
    descripcion: 'Necesito que alguien pasee a mi perro el sábado.',
    categoria: CategoriaFavor.mascotas,
    zona: 'Centro',
    tiempoEstimadoMin: minutos,
    precio: 150,
    estado: estado,
    solicitanteId: 'ana',
    solicitanteNombre: 'Ana López',
    voluntarioId: voluntarioId,
    voluntarioNombre: voluntarioId == null ? null : 'Luis Pérez',
    postulantesIds: const ['luis'],
    confirmoSolicitante: confirmoSolicitante,
    confirmoVoluntario: confirmoVoluntario,
    creadoEn: DateTime(2026, 12, 1, 10),
  );
}

Valoracion valoracionDePrueba(int estrellas) => Valoracion(
  id: 'v$estrellas',
  favorId: 'f1',
  favorTitulo: 'Pasear a Toby',
  autorId: 'ana',
  autorNombre: 'Ana',
  destinatarioId: 'luis',
  estrellas: estrellas,
  comentario: 'Muy amable',
  autorFueVoluntario: false,
  creadoEn: DateTime(2026, 12, 2),
);

void main() {
  group('Favor', () {
    test('se convierte a mapa y de vuelta sin perder datos', () {
      final original = favorDePrueba();
      final mapa = original.aMapa()
        ..['creadoEn'] = Timestamp.fromDate(original.creadoEn);
      final copia = Favor.desdeMapa('f1', mapa);

      expect(copia.titulo, original.titulo);
      expect(copia.categoria, CategoriaFavor.mascotas);
      expect(copia.estado, EstadoFavor.solicitado);
      expect(copia.tiempoEstimadoMin, 90);
      expect(copia.precio, 150);
      expect(copia.postulantesIds, ['luis']);
      expect(copia.creadoEn, original.creadoEn);
      expect(mapa['categoria'], 'mascotas');
    });

    test('usa valores seguros si faltan campos en Firestore', () {
      final favor = Favor.desdeMapa('x', const {});
      expect(favor.categoria, CategoriaFavor.otro);
      expect(favor.estado, EstadoFavor.solicitado);
      expect(favor.postulantesIds, isEmpty);
      expect(favor.precioLegible, 'Gratis');
    });

    test('muestra el tiempo estimado de forma legible', () {
      expect(favorDePrueba(minutos: 45).tiempoLegible, '45 min');
      expect(favorDePrueba(minutos: 60).tiempoLegible, '1 h');
      expect(favorDePrueba(minutos: 90).tiempoLegible, '1 h 30 min');
    });

    test('muestra el precio en lempiras', () {
      final favor = favorDePrueba();
      expect(favor.precioLegible, 'L 150');
      expect(favor.copyWith(precio: 1500).precioLegible, 'L 1,500');
      expect(favor.copyWith(precio: 0).precioLegible, 'Gratis');
    });

    test('identifica el rol y las confirmaciones de cada persona', () {
      final favor = favorDePrueba(
        estado: EstadoFavor.enProceso,
        voluntarioId: 'luis',
        confirmoVoluntario: true,
      );
      expect(favor.esSolicitante('ana'), isTrue);
      expect(favor.esVoluntario('luis'), isTrue);
      expect(favor.esParticipante('otro'), isFalse);
      expect(favor.yaConfirmo('luis'), isTrue);
      expect(favor.yaConfirmo('ana'), isFalse);
    });
  });

  group('Favores que esperan una acción', () {
    test('si una persona confirma, le toca a la otra', () {
      final favor = favorDePrueba(
        estado: EstadoFavor.enProceso,
        voluntarioId: 'luis',
        confirmoSolicitante: true,
      );
      expect(favor.faltaMiConfirmacion('luis'), isTrue);
      expect(favor.esperaAccionDe('luis'), isTrue);
      expect(favor.esperaAccionDe('ana'), isFalse);
      expect(favor.esperaAccionDe('otro'), isFalse);
      expect(favor.nombreDeLaOtra('luis'), 'Ana López');
      expect(favor.nombreDeLaOtra('ana'), 'Luis Pérez');
    });

    test('también funciona si confirma primero quien ayuda', () {
      final favor = favorDePrueba(
        estado: EstadoFavor.enProceso,
        voluntarioId: 'luis',
        confirmoVoluntario: true,
      );
      expect(favor.faltaMiConfirmacion('ana'), isTrue);
      expect(favor.faltaMiConfirmacion('luis'), isFalse);
    });

    test('no hay nada pendiente si nadie confirmó o ya se completó', () {
      final enProceso = favorDePrueba(
        estado: EstadoFavor.enProceso,
        voluntarioId: 'luis',
      );
      final completado = favorDePrueba(
        estado: EstadoFavor.completado,
        voluntarioId: 'luis',
        confirmoSolicitante: true,
        confirmoVoluntario: true,
      );
      for (final uid in ['ana', 'luis']) {
        expect(enProceso.esperaAccionDe(uid), isFalse);
        expect(completado.esperaAccionDe(uid), isFalse);
      }
    });

    test('quien pidió debe elegir y quien fue elegido debe comenzar', () {
      expect(favorDePrueba().esperaAccionDe('ana'), isTrue);
      expect(favorDePrueba().esperaAccionDe('luis'), isFalse);
      final aceptado = favorDePrueba(
        estado: EstadoFavor.aceptado,
        voluntarioId: 'luis',
      );
      expect(aceptado.esperaAccionDe('luis'), isTrue);
      expect(aceptado.esperaAccionDe('ana'), isFalse);
    });
  });

  group('EstadoFavor', () {
    test('solo acepta voluntarios y ediciones mientras está solicitado', () {
      expect(EstadoFavor.solicitado.aceptaVoluntarios, isTrue);
      expect(EstadoFavor.aceptado.aceptaVoluntarios, isFalse);
      expect(EstadoFavor.solicitado.esEditable, isTrue);
      expect(EstadoFavor.enProceso.esEditable, isFalse);
    });

    test('convierte texto desconocido al estado inicial', () {
      expect(EstadoFavor.desdeNombre('enProceso'), EstadoFavor.enProceso);
      expect(EstadoFavor.desdeNombre('???'), EstadoFavor.solicitado);
    });
  });

  test('Usuario obtiene sus iniciales', () {
    expect(Usuario.inicialesDe('Ana María López'), 'AL');
    expect(Usuario.inicialesDe('luis'), 'L');
    expect(Usuario.inicialesDe('   '), '?');
  });

  group('Reputación e insignias', () {
    test('calcula el promedio de estrellas', () {
      final r = Reputacion.calcular(
        favoresRealizados: 2,
        valoraciones: [valoracionDePrueba(5), valoracionDePrueba(4)],
      );
      expect(r.promedioEstrellas, 4.5);
      expect(r.totalValoraciones, 2);
    });

    test('sin valoraciones el promedio es cero', () {
      final r = Reputacion.calcular(favoresRealizados: 0, valoraciones: []);
      expect(r.promedioEstrellas, 0);
      expect(r.insignias, isEmpty);
    });

    test('otorga insignias según los favores y estrellas', () {
      final r = Reputacion.calcular(
        favoresRealizados: 5,
        valoraciones: List.generate(3, (_) => valoracionDePrueba(5)),
      );
      final titulos = r.insignias.map((i) => i.titulo);
      expect(
        titulos,
        containsAll(['Primer eslabón', 'Mano amiga', 'Cinco estrellas']),
      );
      expect(titulos, isNot(contains('Pilar del barrio')));
    });
  });
}
