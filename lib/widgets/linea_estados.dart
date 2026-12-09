import 'package:flutter/material.dart';

import '../models/estado_favor.dart';
import '../theme/app_theme.dart';

/// Muestra en qué paso va el favor:
/// Solicitado → Aceptado → En proceso → Completado.
class LineaEstados extends StatelessWidget {
  const LineaEstados({super.key, required this.estado});

  final EstadoFavor estado;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final colorActivo = AppTheme.colorDeEstado(
      estado,
      Theme.of(context).brightness,
    );
    final pasos = EstadoFavor.values;
    final actual = estado.index;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < pasos.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: i == 0
                          ? const SizedBox()
                          : _Linea(
                              color: i <= actual
                                  ? colorActivo
                                  : esquema.outlineVariant,
                            ),
                    ),
                    _Circulo(
                      numero: i + 1,
                      hecho:
                          i < actual ||
                          (i == actual && estado == EstadoFavor.completado),
                      activo: i <= actual,
                      color: colorActivo,
                    ),
                    Expanded(
                      child: i == pasos.length - 1
                          ? const SizedBox()
                          : _Linea(
                              color: i < actual
                                  ? colorActivo
                                  : esquema.outlineVariant,
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  pasos[i].etiqueta,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: i == actual ? FontWeight.w800 : FontWeight.w500,
                    color: i <= actual ? esquema.onSurface : esquema.outline,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(height: 3, color: color);
}

class _Circulo extends StatelessWidget {
  const _Circulo({
    required this.numero,
    required this.hecho,
    required this.activo,
    required this.color,
  });

  final int numero;
  final bool hecho;
  final bool activo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: activo ? color : Colors.transparent,
        border: Border.all(
          color: activo ? color : esquema.outlineVariant,
          width: 2,
        ),
      ),
      child: hecho
          ? Icon(Icons.check_rounded, size: 18, color: esquema.surface)
          : Text(
              '$numero',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: activo ? esquema.surface : esquema.outline,
              ),
            ),
    );
  }
}
