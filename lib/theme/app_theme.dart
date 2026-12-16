import 'package:flutter/material.dart';

import '../models/estado_favor.dart';

/// Identidad visual de Encarguitos: tonos cálidos (terracota y crema)
/// con verde salvia como acento.
class AppTheme {
  AppTheme._();

  static const Color terracota = Color(0xFFB4492F);
  static const Color salvia = Color(0xFF2F5D50);
  static const Color crema = Color(0xFFFBF5EE);
  static const Color nocheCalida = Color(0xFF171311);

  static ThemeData claro() => _construir(Brightness.light);
  static ThemeData oscuro() => _construir(Brightness.dark);

  static ThemeData _construir(Brightness brillo) {
    final esClaro = brillo == Brightness.light;
    final esquema =
        ColorScheme.fromSeed(
          seedColor: terracota,
          brightness: brillo,
          // "fidelity" conserva el tono exacto de la semilla.
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        ).copyWith(
          secondary: esClaro ? salvia : const Color(0xFF9CCFBE),
          onSecondary: esClaro ? Colors.white : const Color(0xFF0B2A21),
          secondaryContainer: esClaro
              ? const Color(0xFFD5EADF)
              : const Color(0xFF244A3F),
          onSecondaryContainer: esClaro
              ? const Color(0xFF0E2E24)
              : const Color(0xFFD5EADF),
        );

    final base = esClaro ? ThemeData.light() : ThemeData.dark();
    TextStyle? titulo(TextStyle? estilo) =>
        estilo?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.3);

    final textTheme = base.textTheme
        .copyWith(
          displaySmall: titulo(base.textTheme.displaySmall),
          headlineMedium: titulo(base.textTheme.headlineMedium),
          headlineSmall: titulo(base.textTheme.headlineSmall),
          titleLarge: titulo(base.textTheme.titleLarge),
        )
        .apply(bodyColor: esquema.onSurface, displayColor: esquema.onSurface);

    final fondo = esClaro ? crema : nocheCalida;
    final bordeRedondeado = BorderRadius.circular(14);

    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      brightness: brillo,
      textTheme: textTheme,
      scaffoldBackgroundColor: fondo,
      appBarTheme: AppBarTheme(
        backgroundColor: fondo,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 22),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: esClaro ? Colors.white : const Color(0xFF221C19),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: esquema.outlineVariant.withValues(alpha: .6)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: esClaro ? Colors.white : const Color(0xFF221C19),
        border: OutlineInputBorder(borderRadius: bordeRedondeado),
        enabledBorder: OutlineInputBorder(
          borderRadius: bordeRedondeado,
          borderSide: BorderSide(color: esquema.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: bordeRedondeado,
          borderSide: BorderSide(color: esquema.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: bordeRedondeado),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: bordeRedondeado),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: esquema.outlineVariant),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: esquema.primary,
        foregroundColor: esquema.onPrimary,
        extendedTextStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: esClaro ? Colors.white : const Color(0xFF221C19),
        indicatorColor: esquema.primaryContainer,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: fondo,
        indicatorColor: esquema.primaryContainer,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: DividerThemeData(color: esquema.outlineVariant),
    );
  }

  /// Color que identifica cada estado del favor.
  static Color colorDeEstado(EstadoFavor estado, Brightness brillo) {
    final claro = brillo == Brightness.light;
    switch (estado) {
      case EstadoFavor.solicitado:
        return claro ? const Color(0xFFB7791F) : const Color(0xFFF0B85A);
      case EstadoFavor.aceptado:
        return claro ? const Color(0xFF2F6DA3) : const Color(0xFF8DBDEB);
      case EstadoFavor.enProceso:
        return claro ? const Color(0xFF7A4FA0) : const Color(0xFFC6A6E6);
      case EstadoFavor.completado:
        return claro ? const Color(0xFF2E7D5B) : const Color(0xFF8BD3B0);
    }
  }
}
