import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Logotipo de la app: dos eslabones entrelazados.
class LogoEslabon extends StatelessWidget {
  const LogoEslabon({super.key, this.tamano = 48, this.conNombre = false});

  final double tamano;
  final bool conNombre;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final logo = SizedBox.square(
      dimension: tamano,
      child: CustomPaint(
        painter: _PintorEslabones(
          colorA: esquema.primary,
          colorB: esquema.secondary,
        ),
      ),
    );
    if (!conNombre) return logo;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        logo,
        SizedBox(width: tamano * .25),
        Text(
          'Eslabón',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontSize: tamano * .6, color: esquema.onSurface),
        ),
      ],
    );
  }
}

class _PintorEslabones extends CustomPainter {
  _PintorEslabones({required this.colorA, required this.colorB});

  final Color colorA;
  final Color colorB;

  @override
  void paint(Canvas canvas, Size size) {
    final grosor = size.width * .13;
    final ancho = size.width * .62;
    final alto = size.width * .36;
    final radio = Radius.circular(alto / 2);

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-math.pi / 4);

    Paint pincel(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round;

    final eslabonA = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(-ancho * .28, 0),
        width: ancho,
        height: alto,
      ),
      radio,
    );
    final eslabonB = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(ancho * .28, 0),
        width: ancho,
        height: alto,
      ),
      radio,
    );

    canvas.drawRRect(eslabonA, pincel(colorA));
    canvas.drawRRect(eslabonB, pincel(colorB));
    // Redibuja un tramo del primer eslabón encima para el efecto entrelazado.
    canvas.clipRect(Rect.fromLTWH(0, -alto, ancho, alto));
    canvas.drawRRect(eslabonA, pincel(colorA));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintorEslabones old) =>
      old.colorA != colorA || old.colorB != colorB;
}
