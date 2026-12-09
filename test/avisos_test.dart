import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/models/categoria_favor.dart';
import 'package:proyecto_final/models/estado_favor.dart';
import 'package:proyecto_final/models/favor.dart';
import 'package:proyecto_final/services/avisos_favores_service.dart';

/// Crea un favor de Ana; Luis y Marta se ofrecieron.
Favor favor({
  EstadoFavor estado = EstadoFavor.solicitado,
  List<String> postulantes = const ['luis'],
  String? voluntarioId,
  bool confirmoSolicitante = false,
  bool confirmoVoluntario = false,
  String? ultimoCambioPor,
}) {
  return Favor(
    id: 'f1',
    titulo: 'Arreglar bicicleta',
    descripcion: 'Se le salió la cadena a mi bicicleta.',
    categoria: CategoriaFavor.reparaciones,
    zona: 'Norte',
    tiempoEstimadoMin: 30,
    estado: estado,
    solicitanteId: 'ana',
    solicitanteNombre: 'Ana',
    voluntarioId: voluntarioId,
    voluntarioNombre: voluntarioId == null ? null : 'Luis',
    postulantesIds: postulantes,
    confirmoSolicitante: confirmoSolicitante,
    confirmoVoluntario: confirmoVoluntario,
    creadoEn: DateTime(2026, 12, 1),
    ultimoCambioPor: ultimoCambioPor,
  );
}

List<String> titulos(Favor antes, Favor ahora, String uid) =>
    AvisosFavoresService.detectarCambios(
      antes,
      ahora,
      uid,
    ).map((a) => a.titulo).toList();

void main() {
  test('avisa al solicitante cuando llega un nuevo voluntario', () {
    final antes = favor(postulantes: ['luis']);
    final ahora = favor(
      postulantes: ['luis', 'marta'],
      ultimoCambioPor: 'marta',
    );
    expect(titulos(antes, ahora, 'ana'), ['Nuevo voluntario']);
  });

  test('no avisa a quien hizo el cambio', () {
    final antes = favor();
    final ahora = favor(
      estado: EstadoFavor.aceptado,
      voluntarioId: 'luis',
      ultimoCambioPor: 'ana',
    );
    expect(titulos(antes, ahora, 'ana'), isEmpty);
  });

  test('avisa al voluntario elegido y a quien no fue elegido', () {
    final antes = favor(postulantes: ['luis', 'marta']);
    final ahora = favor(
      postulantes: ['luis', 'marta'],
      estado: EstadoFavor.aceptado,
      voluntarioId: 'luis',
      ultimoCambioPor: 'ana',
    );
    expect(titulos(antes, ahora, 'luis'), ['¡Te eligieron!']);
    expect(titulos(antes, ahora, 'marta'), ['Favor asignado']);
  });

  test('pide confirmar cuando la otra persona ya confirmó', () {
    final antes = favor(estado: EstadoFavor.enProceso, voluntarioId: 'luis');
    final ahora = favor(
      estado: EstadoFavor.enProceso,
      voluntarioId: 'luis',
      confirmoVoluntario: true,
      ultimoCambioPor: 'luis',
    );
    expect(titulos(antes, ahora, 'ana'), ['Confirma el favor']);
  });

  test('avisa a ambas personas cuando el favor se completa', () {
    final antes = favor(
      estado: EstadoFavor.enProceso,
      voluntarioId: 'luis',
      confirmoSolicitante: true,
    );
    final ahora = favor(
      estado: EstadoFavor.completado,
      voluntarioId: 'luis',
      confirmoSolicitante: true,
      confirmoVoluntario: true,
      ultimoCambioPor: 'luis',
    );
    expect(titulos(antes, ahora, 'ana'), ['¡Favor completado!']);
    // Luis hizo el último cambio, así que no se le avisa a sí mismo.
    expect(titulos(antes, ahora, 'luis'), isEmpty);
  });
}
