import 'package:flutter/material.dart';

/// Tipos de ayuda que se pueden solicitar.
/// En Firestore se guarda el `name` del enum (ej. "mandados").
enum CategoriaFavor {
  mandados('Mandados', Icons.shopping_bag_outlined),
  tutorias('Tutorías', Icons.school_outlined),
  mascotas('Mascotas', Icons.pets_outlined),
  reparaciones('Reparaciones', Icons.handyman_outlined),
  transporte('Transporte', Icons.directions_car_outlined),
  tecnologia('Tecnología', Icons.devices_outlined),
  compania('Compañía', Icons.emoji_people_outlined),
  otro('Otro', Icons.volunteer_activism_outlined);

  const CategoriaFavor(this.etiqueta, this.icono);

  final String etiqueta;
  final IconData icono;

  /// Convierte el texto guardado en la base de datos al enum.
  /// Si el valor no existe, devuelve [otro] para no romper la app.
  static CategoriaFavor desdeNombre(String? nombre) {
    return CategoriaFavor.values.firstWhere(
      (c) => c.name == nombre,
      orElse: () => CategoriaFavor.otro,
    );
  }
}
