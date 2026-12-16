import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:proyecto_final/widgets/animacion_lottie.dart';
import 'package:proyecto_final/widgets/dialogos.dart';
import 'package:proyecto_final/widgets/vista_estado.dart';

void main() {
  test('todas las animaciones existen y se pueden leer', () async {
    for (final animacion in Animacion.values) {
      final bytes = File(animacion.ruta).readAsBytesSync();
      final composicion = await LottieComposition.fromBytes(bytes);
      expect(composicion.duration, greaterThan(Duration.zero));
      expect(composicion.warnings, isEmpty, reason: animacion.name);
    }
  });

  testWidgets('la pantalla de carga muestra animación y mensaje', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: VistaCargando(mensaje: 'Buscando favores...')),
    );
    expect(find.byType(AnimacionLottie), findsOneWidget);
    expect(find.text('Buscando favores...'), findsOneWidget);
  });

  testWidgets('al completar un favor se puede elegir valorar ahora', (
    tester,
  ) async {
    bool? respuesta;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                respuesta = await celebrarFavorCompletado(context),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('¡Favor completado!'), findsOneWidget);

    await tester.tap(find.text('Valorar ahora'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(respuesta, isTrue);
  });
}
