import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Animaciones de la app (las genera tool/generar_lotties.py).
enum Animacion {
  /// Pantallas de carga. Se repite.
  carga,

  /// Un favor se completó. Se muestra una sola vez.
  exito(seRepite: false),

  /// Falló la conexión o una operación.
  error,

  /// No hay contenido. Son ondas: encima va un ícono.
  vacio;

  const Animacion({this.seRepite = true});

  final bool seRepite;

  String get ruta => 'assets/lottie/$name.json';
}

/// Muestra una animación con los colores del tema claro u oscuro.
/// Si la persona desactivó las animaciones en su teléfono, queda fija.
class AnimacionLottie extends StatelessWidget {
  const AnimacionLottie(
    this.animacion, {
    super.key,
    this.tamano = 140,
    this.fondo,
  });

  final Animacion animacion;
  final double tamano;

  /// Color detrás de la animación: separa un eslabón del otro.
  final Color? fondo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final esOscuro = tema.brightness == Brightness.dark;
    final sinMovimiento = MediaQuery.disableAnimationsOf(context);

    // Cambia el color de los trazos que tengan ese nombre en el archivo.
    ValueDelegate<Color> color(String trazo, Color valor) =>
        ValueDelegate.strokeColor(['**', trazo], value: valor);

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: tamano,
        child: Lottie.asset(
          animacion.ruta,
          repeat: animacion.seRepite,
          // Sin movimiento se muestra el final de las que no se repiten
          // (los eslabones ya unidos) y el inicio de las demás.
          controller: sinMovimiento
              ? AlwaysStoppedAnimation(animacion.seRepite ? 0 : 1)
              : null,
          delegates: LottieDelegates(
            values: [
              color(
                'terracota',
                esOscuro ? esquema.primary : esquema.primaryContainer,
              ),
              color('salvia', esquema.secondary),
              color('hueco', fondo ?? tema.scaffoldBackgroundColor),
            ],
          ),
          // Si el archivo no carga, la pantalla sigue siendo útil.
          errorBuilder: (_, _, _) => animacion == Animacion.carga
              ? const Center(child: CircularProgressIndicator())
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}
