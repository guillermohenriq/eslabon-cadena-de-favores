import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'firebase_options.dart';
import 'pages/auth_gate.dart';
import 'services/notificacion_service.dart';
import 'services/preferencias_service.dart';
import 'services/push_service.dart';
import 'theme/app_theme.dart';
import 'widgets/vista_estado.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fechas en español ("12 dic 2026").
  await initializeDateFormatting('es');
  await PreferenciasService.instancia.inicializar();

  String? errorFirebase;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    PushService.instancia.inicializar();
  } catch (e) {
    errorFirebase = 'No se pudo conectar con Firebase.\n$e';
  }

  await NotificacionService.instancia.inicializar();

  runApp(EncarguitosApp(errorFirebase: errorFirebase));
}

class EncarguitosApp extends StatelessWidget {
  const EncarguitosApp({super.key, this.errorFirebase});

  final String? errorFirebase;

  @override
  Widget build(BuildContext context) {
    // Se reconstruye cuando el usuario cambia el tema en su perfil.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: PreferenciasService.instancia.modoTema,
      builder: (context, modoTema, _) {
        return MaterialApp(
          title: 'Encarguitos',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.claro(),
          darkTheme: AppTheme.oscuro(),
          themeMode: modoTema,
          locale: const Locale('es'),
          supportedLocales: const [Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: errorFirebase == null
              ? const AuthGate()
              : Scaffold(body: VistaError(mensaje: errorFirebase!)),
        );
      },
    );
  }
}
