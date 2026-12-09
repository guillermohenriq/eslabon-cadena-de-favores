import 'package:flutter/material.dart';

import 'valoracion.dart';

/// Resumen calculado (no se guarda en Firestore) a partir de los
/// favores realizados y las valoraciones recibidas de una persona.
class Reputacion {
  const Reputacion({
    required this.favoresRealizados,
    required this.totalValoraciones,
    required this.promedioEstrellas,
  });

  final int favoresRealizados;
  final int totalValoraciones;
  final double promedioEstrellas;

  factory Reputacion.calcular({
    required int favoresRealizados,
    required List<Valoracion> valoraciones,
  }) {
    final suma = valoraciones.fold<int>(0, (total, v) => total + v.estrellas);
    return Reputacion(
      favoresRealizados: favoresRealizados,
      totalValoraciones: valoraciones.length,
      promedioEstrellas: valoraciones.isEmpty ? 0 : suma / valoraciones.length,
    );
  }

  /// Elemento diferenciador: insignias que reconocen a quien más ayuda.
  List<Insignia> get insignias {
    return [
      for (final insignia in Insignia.todas)
        if (insignia.seCumple(this)) insignia,
    ];
  }
}

/// Reconocimiento que se gana al ayudar a la comunidad.
class Insignia {
  const Insignia({
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.seCumple,
  });

  final String titulo;
  final String descripcion;
  final IconData icono;
  final bool Function(Reputacion r) seCumple;

  static final List<Insignia> todas = [
    Insignia(
      titulo: 'Primer eslabón',
      descripcion: 'Completó su primer favor',
      icono: Icons.link_rounded,
      seCumple: (r) => r.favoresRealizados >= 1,
    ),
    Insignia(
      titulo: 'Mano amiga',
      descripcion: 'Completó 5 favores',
      icono: Icons.handshake_outlined,
      seCumple: (r) => r.favoresRealizados >= 5,
    ),
    Insignia(
      titulo: 'Pilar del barrio',
      descripcion: 'Completó 10 favores',
      icono: Icons.foundation_outlined,
      seCumple: (r) => r.favoresRealizados >= 10,
    ),
    Insignia(
      titulo: 'Cinco estrellas',
      descripcion: 'Promedio de 4.8 o más con al menos 3 valoraciones',
      icono: Icons.star_rounded,
      seCumple: (r) => r.totalValoraciones >= 3 && r.promedioEstrellas >= 4.8,
    ),
  ];
}
