import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/vista_estado.dart';
import 'auth_page.dart';
import 'inicio_page.dart';

/// Decide qué mostrar según la sesión: login o la app.
/// Al iniciar o cerrar sesión cambia automáticamente.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final Stream<User?> _sesion = AuthService().cambiosDeSesion;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _sesion,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: VistaCargando(mensaje: 'Abriendo Encarguitos...'),
          );
        }
        final usuario = snapshot.data;
        if (usuario == null) return const AuthPage();
        // La key reinicia el estado si cambia la cuenta.
        return InicioPage(key: ValueKey(usuario.uid), usuarioAuth: usuario);
      },
    );
  }
}
