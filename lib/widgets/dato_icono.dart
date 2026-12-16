import 'package:flutter/material.dart';

/// Pequeño dato con ícono, por ejemplo: 📍 Centro · ⏱ 30 min.
class DatoIcono extends StatelessWidget {
  const DatoIcono({
    super.key,
    required this.icono,
    required this.texto,
    this.destacado = false,
  });

  final IconData icono;
  final String texto;

  /// Resalta el dato, por ejemplo el precio.
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final color = destacado ? esquema.secondary : esquema.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 16, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            texto,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: destacado ? FontWeight.w800 : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// Encabezado de una sección dentro de una pantalla.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion({super.key, required this.texto, this.extra});

  final String texto;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              texto,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          ?extra,
        ],
      ),
    );
  }
}
