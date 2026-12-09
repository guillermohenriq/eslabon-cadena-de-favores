import 'package:flutter/material.dart';

import '../models/usuario.dart';

/// Círculo con las iniciales de la persona. El color se deriva del
/// nombre, así cada persona conserva siempre el mismo color.
class AvatarUsuario extends StatelessWidget {
  const AvatarUsuario({super.key, required this.nombre, this.radio = 20});

  final String nombre;
  final double radio;

  static const List<Color> _colores = [
    Color(0xFFB4492F),
    Color(0xFF2F5D50),
    Color(0xFF8A5A2B),
    Color(0xFF5B4B8A),
    Color(0xFF2F6DA3),
    Color(0xFF9C3D5B),
  ];

  @override
  Widget build(BuildContext context) {
    final indice =
        nombre.codeUnits.fold<int>(0, (a, b) => a + b) % _colores.length;
    return CircleAvatar(
      radius: radio,
      backgroundColor: _colores[indice],
      child: Text(
        Usuario.inicialesDe(nombre),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: radio * .8,
        ),
      ),
    );
  }
}
