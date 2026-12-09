import 'package:flutter/material.dart';

const Color _colorEstrella = Color(0xFFE0A030);

/// Muestra un promedio de estrellas (admite medias estrellas).
class EstrellasFijas extends StatelessWidget {
  const EstrellasFijas({super.key, required this.valor, this.tamano = 16});

  final double valor;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${valor.toStringAsFixed(1)} de 5 estrellas',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              valor >= i
                  ? Icons.star_rounded
                  : valor >= i - .5
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
              size: tamano,
              color: _colorEstrella,
            ),
        ],
      ),
    );
  }
}

/// Permite elegir de 1 a 5 estrellas tocando cada una.
class SelectorEstrellas extends StatelessWidget {
  const SelectorEstrellas({
    super.key,
    required this.valor,
    required this.alCambiar,
  });

  final int valor;
  final ValueChanged<int> alCambiar;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            tooltip: '$i ${i == 1 ? 'estrella' : 'estrellas'}',
            iconSize: 40,
            onPressed: () => alCambiar(i),
            icon: Icon(
              i <= valor ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _colorEstrella,
            ),
          ),
      ],
    );
  }
}
