import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/models/usuario.dart';
import 'package:proyecto_final/pages/formulario_favor_page.dart';

const ana = Usuario(
  id: 'ana',
  nombre: 'Ana',
  email: 'ana@correo.com',
  zona: 'Centro',
);

void main() {
  testWidgets('el precio es obligatorio y se puede elegir gratis', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: FormularioFavorPage(yo: ana)),
    );

    await tester.tap(find.text('Publicar solicitud'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un precio, o 0 si es gratis.'), findsOneWidget);

    await tester.tap(find.text('Gratis'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un precio, o 0 si es gratis.'), findsNothing);
  });

  testWidgets('el error de categoría desaparece al elegir una', (tester) async {
    // Pantalla alta para que el botón de publicar esté visible.
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: FormularioFavorPage(yo: ana)),
    );

    await tester.tap(find.text('Publicar solicitud'));
    await tester.pumpAndSettle();
    expect(find.text('Elige una categoría.'), findsOneWidget);

    await tester.tap(find.text('Mandados'));
    await tester.pumpAndSettle();
    expect(find.text('Elige una categoría.'), findsNothing);
  });
}
