import 'package:flutter/material.dart';

import '../models/oferta.dart';
import '../utils/formato.dart';
import 'avatar_usuario.dart';
import 'estrellas.dart';

/// Voluntario que se ofreció para un favor, con su reputación.
class TarjetaOferta extends StatelessWidget {
  const TarjetaOferta({
    super.key,
    required this.oferta,
    required this.alVerPerfil,
    this.alElegir,
    this.eligiendo = false,
  });

  final Oferta oferta;
  final VoidCallback alVerPerfil;

  /// Si es null no se muestra el botón "Elegir".
  final VoidCallback? alElegir;
  final bool eligiendo;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: alVerPerfil,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AvatarUsuario(nombre: oferta.voluntarioNombre),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      oferta.voluntarioNombre,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        if (oferta.promedioEstrellas > 0)
                          EstrellasFijas(
                            valor: oferta.promedioEstrellas,
                            tamano: 14,
                          )
                        else
                          Text(
                            'Sin valoraciones',
                            style: TextStyle(
                              fontSize: 12,
                              color: esquema.onSurfaceVariant,
                            ),
                          ),
                        Text(
                          '· ${oferta.favoresRealizados} favores · '
                          '${Formato.fechaRelativa(oferta.creadoEn)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: esquema.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    if (oferta.mensaje.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        '“${oferta.mensaje}”',
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),
              if (alElegir != null) ...[
                const SizedBox(width: 8),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: eligiendo ? null : alElegir,
                  child: eligiendo
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Elegir'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
