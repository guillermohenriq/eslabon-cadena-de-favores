import 'package:flutter/material.dart';

import '../models/estado_favor.dart';
import '../models/favor.dart';
import '../utils/formato.dart';
import 'avatar_usuario.dart';
import 'chip_estado.dart';
import 'dato_icono.dart';

/// Tarjeta resumen de un favor, usada en todas las listas.
class TarjetaFavor extends StatelessWidget {
  const TarjetaFavor({
    super.key,
    required this.favor,
    required this.alTocar,
    this.uidActual,
    this.nota,
  });

  final Favor favor;
  final VoidCallback alTocar;

  /// Si se indica, la tarjeta muestra "Tú" cuando el favor es propio.
  final String? uidActual;

  /// Texto destacado opcional, por ejemplo "Te eligieron" o "Falta tu valoración".
  final String? nota;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final esMio = uidActual != null && favor.esSolicitante(uidActual!);
    final voluntarios = favor.postulantesIds.length;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          // spaceBetween deja el pie de la tarjeta abajo cuando la
          // cuadrícula estira las tarjetas de una fila a la misma altura.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: esquema.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          favor.categoria.icono,
                          color: esquema.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              favor.categoria.etiqueta.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                letterSpacing: 1,
                                fontWeight: FontWeight.w800,
                                color: esquema.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              favor.titulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: tema.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChipEstado(estado: favor.estado),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    favor.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: esquema.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      DatoIcono(
                        icono: Icons.payments_outlined,
                        texto: favor.precioLegible,
                        destacado: true,
                      ),
                      DatoIcono(icono: Icons.place_outlined, texto: favor.zona),
                      DatoIcono(
                        icono: Icons.schedule_rounded,
                        texto: favor.tiempoLegible,
                      ),
                      if (favor.estado == EstadoFavor.solicitado &&
                          voluntarios > 0)
                        DatoIcono(
                          icono: Icons.group_outlined,
                          texto: voluntarios == 1
                              ? '1 voluntario'
                              : '$voluntarios voluntarios',
                        ),
                    ],
                  ),
                  if (nota != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: esquema.secondaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: esquema.onSecondaryContainer,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              nota!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: esquema.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
              Row(
                children: [
                  AvatarUsuario(nombre: favor.solicitanteNombre, radio: 12),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      esMio ? 'Tú' : favor.solicitanteNombre,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    Formato.fechaRelativa(favor.creadoEn),
                    style: TextStyle(
                      fontSize: 12,
                      color: esquema.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
