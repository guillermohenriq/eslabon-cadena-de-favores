import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/models/categoria_favor.dart';
import 'package:proyecto_final/models/estado_favor.dart';
import 'package:proyecto_final/models/favor.dart';
import 'package:proyecto_final/theme/app_theme.dart';
import 'package:proyecto_final/widgets/chip_estado.dart';
import 'package:proyecto_final/widgets/estrellas.dart';
import 'package:proyecto_final/widgets/linea_estados.dart';
import 'package:proyecto_final/widgets/tarjeta_favor.dart';
import 'package:proyecto_final/widgets/vista_estado.dart';

Widget envolver(Widget hijo) => MaterialApp(
  theme: AppTheme.claro(),
  home: Scaffold(body: hijo),
);

void main() {
  testWidgets('ChipEstado muestra la etiqueta del estado', (tester) async {
    await tester.pumpWidget(
      envolver(const ChipEstado(estado: EstadoFavor.enProceso)),
    );
    expect(find.text('En proceso'), findsOneWidget);
  });

  testWidgets('LineaEstados muestra los cuatro pasos', (tester) async {
    await tester.pumpWidget(
      envolver(const LineaEstados(estado: EstadoFavor.aceptado)),
    );
    for (final estado in EstadoFavor.values) {
      expect(find.text(estado.etiqueta), findsOneWidget);
    }
    // El primer paso ya se completó: muestra un check.
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('VistaVacia muestra su acción', (tester) async {
    var tocado = false;
    await tester.pumpWidget(
      envolver(
        VistaVacia(
          icono: Icons.search_off,
          titulo: 'Sin resultados',
          mensaje: 'Prueba otros filtros',
          accion: TextButton(
            onPressed: () => tocado = true,
            child: const Text('Limpiar'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Limpiar'));
    expect(tocado, isTrue);
  });

  testWidgets('SelectorEstrellas informa la estrella elegida', (tester) async {
    var valor = 0;
    await tester.pumpWidget(
      envolver(SelectorEstrellas(valor: 0, alCambiar: (v) => valor = v)),
    );
    await tester.tap(find.byTooltip('4 estrellas'));
    expect(valor, 4);
  });

  testWidgets('TarjetaFavor muestra "Tú" en los favores propios', (
    tester,
  ) async {
    final favor = Favor(
      id: 'f1',
      titulo: 'Clases de guitarra',
      descripcion: 'Busco a alguien que me enseñe acordes básicos.',
      categoria: CategoriaFavor.tutorias,
      zona: 'Sur',
      tiempoEstimadoMin: 60,
      precio: 200,
      estado: EstadoFavor.solicitado,
      solicitanteId: 'ana',
      solicitanteNombre: 'Ana López',
      postulantesIds: const ['luis', 'marta'],
      creadoEn: DateTime.now(),
    );
    await tester.pumpWidget(
      envolver(TarjetaFavor(favor: favor, uidActual: 'ana', alTocar: () {})),
    );
    expect(find.text('Clases de guitarra'), findsOneWidget);
    expect(find.text('Tú'), findsOneWidget);
    expect(find.text('2 voluntarios'), findsOneWidget);
    expect(find.text('1 h'), findsOneWidget);
    expect(find.text('L 200'), findsOneWidget);
  });
}
