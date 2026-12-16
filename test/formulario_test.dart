import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/models/usuario.dart';
import 'package:proyecto_final/pages/formulario_favor_page.dart';

void main() {
  testWidgets('el error de categoría desaparece al elegir una', (tester) async {
    // Pantalla alta para que el botón de publicar esté visible.
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    const ana = Usuario(
      id: 'ana',
      nombre: 'Ana',
      email: 'ana@correo.com',
      zona: 'Centro',
    );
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
