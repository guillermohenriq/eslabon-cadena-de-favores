import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

/// Error con un mensaje listo para mostrarse al usuario.
/// Los servicios convierten cualquier error técnico a este tipo,
/// así las pantallas solo tienen que mostrar `error.mensaje`.
class ServicioExcepcion implements Exception {
  const ServicioExcepcion(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;

  /// Traduce errores de Firebase u otros a un mensaje comprensible.
  factory ServicioExcepcion.desde(Object error) {
    if (error is ServicioExcepcion) return error;
    if (error is TimeoutException) {
      return const ServicioExcepcion(
        'La conexión está lenta. Revisa tu internet; los cambios pendientes '
        'se enviarán cuando vuelva la conexión.',
      );
    }
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return const ServicioExcepcion(
            'No tienes permiso para realizar esta acción.',
          );
        case 'unavailable':
          return const ServicioExcepcion(
            'Sin conexión con el servidor. Revisa tu internet e inténtalo de nuevo.',
          );
        case 'not-found':
          return const ServicioExcepcion('El elemento ya no existe.');
        case 'aborted':
        case 'failed-precondition':
          return const ServicioExcepcion(
            'Alguien modificó este favor al mismo tiempo. Inténtalo de nuevo.',
          );
        default:
          return ServicioExcepcion(
            'Ocurrió un error (${error.code}). Inténtalo de nuevo.',
          );
      }
    }
    return const ServicioExcepcion(
      'Ocurrió un error inesperado. Inténtalo de nuevo.',
    );
  }
}

/// Ejecuta una operación remota con tiempo límite y traduce sus errores.
Future<T> ejecutarRemoto<T>(Future<T> Function() operacion) async {
  try {
    return await operacion().timeout(const Duration(seconds: 15));
  } catch (error) {
    throw ServicioExcepcion.desde(error);
  }
}
