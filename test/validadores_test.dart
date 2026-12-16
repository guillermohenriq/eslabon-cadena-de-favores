import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/utils/formato.dart';
import 'package:proyecto_final/utils/validadores.dart';

void main() {
  group('Validadores', () {
    test('email', () {
      expect(Validadores.email(''), isNotNull);
      expect(Validadores.email('ana@'), isNotNull);
      expect(Validadores.email('ana@correo.com'), isNull);
    });

    test('contraseña y confirmación', () {
      expect(Validadores.contrasena('123'), isNotNull);
      expect(Validadores.contrasena('123456'), isNull);
      final confirmar = Validadores.confirmarContrasena('secreta1');
      expect(confirmar('otra'), 'Las contraseñas no coinciden.');
      expect(confirmar('secreta1'), isNull);
    });

    test('nombre no acepta números ni textos muy cortos', () {
      expect(Validadores.nombre('Al'), isNotNull);
      expect(Validadores.nombre('Ana 2'), isNotNull);
      expect(Validadores.nombre('Ana López'), isNull);
    });

    test('título y descripción respetan los límites', () {
      expect(Validadores.titulo('Hola'), isNotNull);
      expect(Validadores.titulo('Ayuda con mudanza'), isNull);
      expect(Validadores.descripcion('Muy corta'), isNotNull);
      expect(
        Validadores.descripcion('Necesito ayuda para cargar cajas.'),
        isNull,
      );
    });

    test('precio entre 0 y 10000 lempiras', () {
      expect(Validadores.precio(''), isNotNull);
      expect(Validadores.precio('abc'), isNotNull);
      expect(Validadores.precio('10001'), isNotNull);
      expect(Validadores.precio('0'), isNull);
      expect(Validadores.precio('150'), isNull);
    });

    test('tiempo estimado entre 5 y 480 minutos', () {
      expect(Validadores.tiempoEstimado(''), isNotNull);
      expect(Validadores.tiempoEstimado('abc'), isNotNull);
      expect(Validadores.tiempoEstimado('2'), isNotNull);
      expect(Validadores.tiempoEstimado('600'), isNotNull);
      expect(Validadores.tiempoEstimado('45'), isNull);
    });

    test('el mensaje de oferta es opcional', () {
      expect(Validadores.mensajeOferta(''), isNull);
      expect(Validadores.mensajeOferta('x' * 201), isNotNull);
    });
  });

  group('Formato', () {
    test('normaliza tildes y mayúsculas para buscar', () {
      expect(
        Formato.normalizar('  Tutoría de MATEMÁTICAS '),
        'tutoria de matematicas',
      );
      expect(Formato.normalizar('Niño'), 'nino');
    });

    test('fecha relativa', () {
      final ahora = DateTime(2026, 12, 8, 12);
      expect(Formato.fechaRelativa(ahora, ahora: ahora), 'justo ahora');
      expect(
        Formato.fechaRelativa(DateTime(2026, 12, 8, 11, 30), ahora: ahora),
        'hace 30 min',
      );
      expect(
        Formato.fechaRelativa(DateTime(2026, 12, 7, 11), ahora: ahora),
        'ayer',
      );
    });
  });
}
