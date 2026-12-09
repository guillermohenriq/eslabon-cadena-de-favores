import 'package:flutter/material.dart';

import '../models/zonas.dart';
import '../services/auth_service.dart';
import '../services/preferencias_service.dart';
import '../services/servicio_excepcion.dart';
import '../theme/app_theme.dart';
import '../utils/validadores.dart';
import '../widgets/boton_carga.dart';
import '../widgets/campo_texto.dart';
import '../widgets/dialogos.dart';
import '../widgets/logo_eslabon.dart';

/// Pantalla 1: iniciar sesión o crear una cuenta.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _authService = AuthService();
  final _prefs = PreferenciasService.instancia;

  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _email = TextEditingController();
  final _contrasena = TextEditingController();
  final _confirmacion = TextEditingController();

  bool _esRegistro = false;
  bool _cargando = false;
  String _zona = zonasDisponibles.first;

  @override
  void initState() {
    super.initState();
    // SharedPreferences: recordamos el último correo usado.
    _email.text = _prefs.ultimoEmail ?? '';
  }

  @override
  void dispose() {
    _nombre.dispose();
    _email.dispose();
    _contrasena.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  void _cambiarModo() => setState(() => _esRegistro = !_esRegistro);

  Future<void> _enviar() async {
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) return;

    setState(() => _cargando = true);
    try {
      if (_esRegistro) {
        await _authService.registrar(
          nombre: _nombre.text,
          email: _email.text,
          contrasena: _contrasena.text,
          zona: _zona,
        );
      } else {
        await _authService.iniciarSesion(
          email: _email.text,
          contrasena: _contrasena.text,
        );
      }
      await _prefs.guardarUltimoEmail(_email.text);
      // AuthGate detecta la sesión y abre la pantalla de inicio.
    } on ServicioExcepcion catch (e) {
      if (mounted) mostrarMensaje(context, e.mensaje, esError: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _recuperarContrasena() async {
    final error = Validadores.email(_email.text);
    if (error != null) {
      mostrarMensaje(
        context,
        'Escribe tu correo arriba para enviarte el enlace.',
        esError: true,
      );
      return;
    }
    try {
      await _authService.recuperarContrasena(_email.text);
      if (mounted) {
        mostrarMensaje(
          context,
          'Te enviamos un correo para restablecer tu contraseña.',
        );
      }
    } on ServicioExcepcion catch (e) {
      if (mounted) mostrarMensaje(context, e.mensaje, esError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esAncha = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      body: SafeArea(
        child: esAncha
            ? Row(
                children: [
                  const Expanded(child: _PanelMarca()),
                  Expanded(child: Center(child: _construirFormulario())),
                ],
              )
            : Center(child: _construirFormulario()),
      ),
    );
  }

  Widget _construirFormulario() {
    final tema = Theme.of(context);
    final esAncha = MediaQuery.sizeOf(context).width >= 900;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: AutofillGroup(
          child: Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!esAncha) ...[
                  const Center(child: LogoEslabon(tamano: 64, conNombre: true)),
                  const SizedBox(height: 8),
                  Text(
                    'Cada favor suma un eslabón a tu comunidad.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 32),
                ],
                Text(
                  _esRegistro ? 'Crea tu cuenta' : 'Bienvenido de vuelta',
                  style: tema.textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  _esRegistro
                      ? 'Únete para pedir u ofrecer ayuda en tu zona.'
                      : 'Inicia sesión para ver los favores de tu comunidad.',
                  style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                if (_esRegistro) ...[
                  CampoTexto(
                    controlador: _nombre,
                    etiqueta: 'Nombre completo',
                    icono: Icons.person_outline_rounded,
                    validador: Validadores.nombre,
                    accionTeclado: TextInputAction.next,
                    autocompletado: const [AutofillHints.name],
                  ),
                  const SizedBox(height: 14),
                ],
                CampoTexto(
                  controlador: _email,
                  etiqueta: 'Correo electrónico',
                  icono: Icons.mail_outline_rounded,
                  validador: Validadores.email,
                  teclado: TextInputType.emailAddress,
                  accionTeclado: TextInputAction.next,
                  autocompletado: const [AutofillHints.email],
                ),
                const SizedBox(height: 14),
                CampoContrasena(
                  controlador: _contrasena,
                  validador: Validadores.contrasena,
                  esNueva: _esRegistro,
                  accionTeclado: _esRegistro
                      ? TextInputAction.next
                      : TextInputAction.done,
                  alEnviar: _esRegistro ? null : (_) => _enviar(),
                ),
                if (_esRegistro) ...[
                  const SizedBox(height: 14),
                  CampoContrasena(
                    controlador: _confirmacion,
                    etiqueta: 'Repite la contraseña',
                    esNueva: true,
                    validador: (v) =>
                        Validadores.confirmarContrasena(_contrasena.text)(v),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _zona,
                    decoration: const InputDecoration(
                      labelText: '¿En qué zona vives?',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                    items: [
                      for (final zona in zonasDisponibles)
                        DropdownMenuItem(value: zona, child: Text(zona)),
                    ],
                    onChanged: (v) => setState(() => _zona = v ?? _zona),
                  ),
                ],
                if (!_esRegistro)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _cargando ? null : _recuperarContrasena,
                      child: const Text('¿Olvidaste tu contraseña?'),
                    ),
                  ),
                const SizedBox(height: 20),
                BotonCarga(
                  texto: _esRegistro ? 'Crear cuenta' : 'Iniciar sesión',
                  icono: _esRegistro
                      ? Icons.person_add_alt_1_rounded
                      : Icons.login_rounded,
                  cargando: _cargando,
                  alPresionar: _enviar,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _cargando ? null : _cambiarModo,
                  child: Text(
                    _esRegistro
                        ? '¿Ya tienes cuenta? Inicia sesión'
                        : '¿Eres nuevo? Crea una cuenta',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Panel de bienvenida que se muestra a la izquierda en pantallas anchas.
class _PanelMarca extends StatelessWidget {
  const _PanelMarca();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    const pasos = [
      (
        Icons.campaign_outlined,
        'Pide ayuda',
        'Publica lo que necesitas en tu zona.',
      ),
      (
        Icons.handshake_outlined,
        'Elige a tu voluntario',
        'Mira su reputación antes de decidir.',
      ),
      (
        Icons.star_outline_rounded,
        'Confirma y valora',
        'Ambos confirman y se califican.',
      ),
    ];
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          // Colores fijos de la marca: el texto blanco se lee bien en ambos temas.
          colors: [AppTheme.terracota, AppTheme.salvia],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const LogoEslabon(tamano: 56),
          ),
          const SizedBox(height: 32),
          Text(
            'Cada favor suma un eslabón a tu comunidad.',
            style: tema.displaySmall?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 40),
          for (final (icono, titulo, detalle) in pasos)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.white.withValues(alpha: .18),
                    child: Icon(icono, color: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          detalle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
