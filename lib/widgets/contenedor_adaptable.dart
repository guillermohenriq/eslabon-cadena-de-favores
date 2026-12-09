import 'package:flutter/material.dart';

/// Puntos de quiebre para teléfono, tablet y escritorio.
class Pantalla {
  Pantalla._();

  static const double anchoTablet = 600;
  static const double anchoEscritorio = 1000;

  static bool esAncha(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= anchoTablet;

  static bool esEscritorio(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= anchoEscritorio;
}

/// Centra el contenido y limita su ancho para que los formularios
/// y textos no se estiren demasiado en tablet o escritorio.
class ContenedorAdaptable extends StatelessWidget {
  const ContenedorAdaptable({
    super.key,
    required this.child,
    this.maxAncho = 720,
  });

  final Widget child;
  final double maxAncho;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxAncho),
        child: child,
      ),
    );
  }
}

/// Lista que se convierte en cuadrícula cuando hay espacio:
/// 1 columna en teléfono, 2 en tablet y 3 o más en escritorio.
class CuadriculaAdaptable extends StatelessWidget {
  const CuadriculaAdaptable({
    super.key,
    required this.cantidad,
    required this.constructor,
    this.anchoMinimoItem = 340,
    this.espacio = 12,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 96),
  });

  final int cantidad;
  final IndexedWidgetBuilder constructor;
  final double anchoMinimoItem;
  final double espacio;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, restricciones) {
        final anchoUtil = restricciones.maxWidth - padding.horizontal;
        final columnas = (anchoUtil / anchoMinimoItem).floor().clamp(1, 4);
        final filas = (cantidad / columnas).ceil();

        return ListView.separated(
          padding: padding,
          itemCount: filas,
          separatorBuilder: (_, _) => SizedBox(height: espacio),
          itemBuilder: (context, fila) {
            if (columnas == 1) return constructor(context, fila);
            // IntrinsicHeight hace que las tarjetas de una fila midan lo mismo.
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < columnas; c++) ...[
                    if (c > 0) SizedBox(width: espacio),
                    Expanded(
                      child: fila * columnas + c < cantidad
                          ? constructor(context, fila * columnas + c)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}
