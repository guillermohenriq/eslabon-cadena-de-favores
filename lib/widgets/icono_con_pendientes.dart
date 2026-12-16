import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Ícono con un contador encima cuando hay favores que esperan una acción.
class IconoConPendientes extends StatelessWidget {
  const IconoConPendientes({
    super.key,
    required this.icono,
    required this.pendientes,
    this.otrosPendientes,
  });

  final IconData icono;
  final ValueListenable<int> pendientes;

  /// Segundo contador que se suma al primero (opcional).
  final ValueListenable<int>? otrosPendientes;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([pendientes, otrosPendientes]),
      builder: (context, _) {
        final total = pendientes.value + (otrosPendientes?.value ?? 0);
        return Badge(
          isLabelVisible: total > 0,
          label: Text(
            '$total',
            semanticsLabel: total == 1 ? '1 pendiente' : '$total pendientes',
          ),
          child: Icon(icono),
        );
      },
    );
  }
}
