import 'package:flutter/material.dart';

import '../models/reputacion.dart';

/// Insignia del perfil. Las que aún no se ganan se ven apagadas
/// para motivar a seguir ayudando.
class TarjetaInsignia extends StatelessWidget {
  const TarjetaInsignia({
    super.key,
    required this.insignia,
    required this.obtenida,
  });

  final Insignia insignia;
  final bool obtenida;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final color = obtenida ? esquema.secondary : esquema.outline;
    return Tooltip(
      message: insignia.descripcion,
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: obtenida
              ? esquema.secondaryContainer
              : esquema.surfaceContainerHighest.withValues(alpha: .5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(
              obtenida ? insignia.icono : Icons.lock_outline_rounded,
              color: color,
              size: 30,
            ),
            const SizedBox(height: 8),
            Text(
              insignia.titulo,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              insignia.descripcion,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: esquema.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
