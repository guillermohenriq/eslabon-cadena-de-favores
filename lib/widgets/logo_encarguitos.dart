import 'package:flutter/material.dart';

/// Rutas de las imágenes de la marca (se generan con tool/generar_marca.py).
abstract final class RecursosMarca {
  static const logoClaro = 'assets/branding/logo_claro.png';
  static const logoOscuro = 'assets/branding/logo_oscuro.png';
  static const iconoApp = 'assets/branding/icono_app.png';
}

/// Logotipo de la app: dos eslabones entrelazados.
///
/// Usa la versión con colores claros cuando el tema es oscuro, para que
/// se lea bien sobre el fondo.
class LogoEncarguitos extends StatelessWidget {
  const LogoEncarguitos({super.key, this.tamano = 48, this.conNombre = false});

  final double tamano;
  final bool conNombre;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esOscuro = tema.brightness == Brightness.dark;
    final logo = Image.asset(
      esOscuro ? RecursosMarca.logoOscuro : RecursosMarca.logoClaro,
      width: tamano,
      height: tamano,
      filterQuality: FilterQuality.medium,
      // Si va junto al nombre, el texto ya lo describe.
      semanticLabel: conNombre ? null : 'Encarguitos',
      excludeFromSemantics: conNombre,
    );
    if (!conNombre) return logo;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        logo,
        SizedBox(width: tamano * .25),
        Text(
          'Encarguitos',
          style: tema.textTheme.headlineMedium?.copyWith(
            fontSize: tamano * .6,
            color: tema.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

/// El ícono de la app tal como se ve en el teléfono (cuadrado redondeado).
class IconoApp extends StatelessWidget {
  const IconoApp({super.key, this.tamano = 80});

  final double tamano;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(tamano * .225),
      child: Image.asset(
        RecursosMarca.iconoApp,
        width: tamano,
        height: tamano,
        filterQuality: FilterQuality.medium,
        semanticLabel: 'Ícono de Encarguitos',
      ),
    );
  }
}
