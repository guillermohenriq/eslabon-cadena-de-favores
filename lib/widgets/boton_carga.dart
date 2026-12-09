import 'package:flutter/material.dart';

/// Botón principal que muestra un indicador mientras la operación
/// está en curso y se desactiva para evitar envíos repetidos.
class BotonCarga extends StatelessWidget {
  const BotonCarga({
    super.key,
    required this.texto,
    required this.alPresionar,
    this.icono,
    this.cargando = false,
    this.contorno = false,
  });

  final String texto;
  final VoidCallback? alPresionar;
  final IconData? icono;
  final bool cargando;

  /// true para la variante secundaria (solo borde).
  final bool contorno;

  @override
  Widget build(BuildContext context) {
    final indicador = SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        color: contorno ? null : Theme.of(context).colorScheme.onPrimary,
      ),
    );
    final iconoFinal = cargando
        ? indicador
        : Icon(icono ?? Icons.check_rounded);
    final accion = cargando ? null : alPresionar;

    return SizedBox(
      width: double.infinity,
      child: contorno
          ? OutlinedButton.icon(
              onPressed: accion,
              icon: iconoFinal,
              label: Text(texto),
            )
          : FilledButton.icon(
              onPressed: accion,
              icon: iconoFinal,
              label: Text(texto),
            ),
    );
  }
}
