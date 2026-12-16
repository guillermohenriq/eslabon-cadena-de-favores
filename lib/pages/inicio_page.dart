import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/aviso.dart';
import '../models/usuario.dart';
import '../services/avisos_favores_service.dart';
import '../services/notificacion_service.dart';
import '../services/preferencias_service.dart';
import '../services/push_service.dart';
import '../services/servicio_excepcion.dart';
import '../services/usuario_service.dart';
import '../widgets/icono_con_pendientes.dart';
import '../widgets/logo_encarguitos.dart';
import '../widgets/vista_estado.dart';
import 'detalle_favor_page.dart';
import 'explorar_page.dart';
import 'formulario_favor_page.dart';
import 'mis_favores_page.dart';
import 'perfil_page.dart';

/// Contenedor principal después de iniciar sesión.
/// Contiene la navegación entre Explorar, Mis favores y Perfil:
/// barra inferior en teléfono y riel lateral en tablet/escritorio.
class InicioPage extends StatefulWidget {
  const InicioPage({super.key, required this.usuarioAuth});

  final User usuarioAuth;

  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  final _usuarioService = UsuarioService();

  int _indice = 0;
  Usuario? _yo;
  String? _error;

  StreamSubscription<Usuario?>? _subPerfil;
  StreamSubscription<String>? _subToques;
  StreamSubscription<String>? _subToquesPush;
  StreamSubscription<Aviso>? _subPush;

  /// Favor tocado en una notificación antes de que cargara el perfil.
  String? _favorPendiente;

  // Avisos en tiempo real sobre mis favores.
  late final _avisos = AvisosFavoresService(
    uid: widget.usuarioAuth.uid,
    alAvisar: _mostrarAviso,
  );

  @override
  void initState() {
    super.initState();
    _cargarPerfil();

    _avisos.iniciar();

    // Al tocar una notificación se abre el favor correspondiente.
    _subToques = NotificacionService.instancia.favoresTocados.listen(
      _abrirFavor,
    );

    // Mensajes enviados desde Firebase (push).
    final push = PushService.instancia;
    _subPush = push.recibidosConAppAbierta.listen(_mostrarAviso);
    _subToquesPush = push.favoresTocados.listen(_abrirFavor);
    push.favorInicial().then((favorId) {
      if (favorId != null) _abrirFavor(favorId);
    });

    // En web el permiso solo puede pedirse tras un toque (se hace en Perfil).
    if (!kIsWeb && PreferenciasService.instancia.notificacionesActivas) {
      NotificacionService.instancia.solicitarPermiso();
    }
  }

  @override
  void dispose() {
    _subPerfil?.cancel();
    _subToques?.cancel();
    _subToquesPush?.cancel();
    _subPush?.cancel();
    _avisos.detener();
    super.dispose();
  }

  Future<void> _cargarPerfil() async {
    if (_error != null) setState(() => _error = null);
    try {
      await _usuarioService.asegurarPerfil(widget.usuarioAuth);
      await _subPerfil?.cancel();
      _subPerfil = _usuarioService
          .escucharUsuario(widget.usuarioAuth.uid)
          .listen(
            _alCambiarPerfil,
            onError: (Object e) =>
                setState(() => _error = ServicioExcepcion.desde(e).mensaje),
          );
    } on ServicioExcepcion catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    }
  }

  void _alCambiarPerfil(Usuario? usuario) {
    final cambioZona = usuario?.zona != _yo?.zona;
    setState(() => _yo = usuario);
    if (usuario == null) return;

    // La zona decide qué mensajes push recibe este dispositivo.
    if (cambioZona && PreferenciasService.instancia.notificacionesActivas) {
      PushService.instancia.activar(usuario.zona);
    }
    final pendiente = _favorPendiente;
    if (pendiente != null) _abrirFavor(pendiente);
  }

  Future<void> _mostrarAviso(Aviso aviso) async {
    if (!PreferenciasService.instancia.notificacionesActivas) return;
    final mostrada = await NotificacionService.instancia.mostrar(aviso);
    // Respaldo: si el sistema no permite notificaciones, aviso dentro de la app.
    if (!mostrada && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('${aviso.titulo}: ${aviso.cuerpo}'),
            duration: const Duration(seconds: 6),
            // Un mensaje general de la comunidad no tiene favor que abrir.
            action: aviso.favorId.isEmpty
                ? null
                : SnackBarAction(
                    label: 'Ver',
                    onPressed: () => _abrirFavor(aviso.favorId),
                  ),
          ),
        );
    }
  }

  void _abrirFavor(String favorId) {
    if (!mounted) return;
    final yo = _yo;
    // Si el perfil aún no carga, se abre en cuanto esté listo.
    _favorPendiente = yo == null ? favorId : null;
    if (yo == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetalleFavorPage(favorId: favorId, yo: yo),
      ),
    );
  }

  void _pedirAyuda() {
    final yo = _yo;
    if (yo == null) return;
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => FormularioFavorPage(yo: yo)));
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        body: VistaError(mensaje: _error!, alReintentar: _cargarPerfil),
      );
    }
    final yo = _yo;
    if (yo == null) {
      return const Scaffold(
        body: VistaCargando(mensaje: 'Preparando tu perfil...'),
      );
    }

    final paginas = [
      ExplorarPage(yo: yo),
      MisFavoresPage(yo: yo, avisos: _avisos),
      PerfilPage(usuarioId: yo.id, yo: yo),
    ];
    // IndexedStack conserva el estado (filtros, scroll) al cambiar de pestaña.
    final contenido = IndexedStack(index: _indice, children: paginas);

    const destinos = [
      (Icons.explore_outlined, Icons.explore, 'Explorar'),
      (
        Icons.volunteer_activism_outlined,
        Icons.volunteer_activism,
        'Mis favores',
      ),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
    ];

    // "Mis favores" lleva un contador con lo que espera una acción mía.
    Widget iconoDe(IconData icono, String texto) => texto == 'Mis favores'
        ? IconoConPendientes(
            icono: icono,
            pendientes: _avisos.pendientesPedidos,
            otrosPendientes: _avisos.pendientesOfrecidos,
          )
        : Icon(icono);

    final ancho = MediaQuery.sizeOf(context).width;
    if (ancho >= 800) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: ancho >= 1200,
              selectedIndex: _indice,
              onDestinationSelected: (i) => setState(() => _indice = i),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    LogoEncarguitos(tamano: 40, conNombre: ancho >= 1200),
                    const SizedBox(height: 24),
                    ancho >= 1200
                        ? FloatingActionButton.extended(
                            onPressed: _pedirAyuda,
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Pedir ayuda'),
                          )
                        : FloatingActionButton(
                            tooltip: 'Pedir ayuda',
                            onPressed: _pedirAyuda,
                            child: const Icon(Icons.add_rounded),
                          ),
                  ],
                ),
              ),
              destinations: [
                for (final (icono, iconoActivo, texto) in destinos)
                  NavigationRailDestination(
                    icon: iconoDe(icono, texto),
                    selectedIcon: iconoDe(iconoActivo, texto),
                    label: Text(texto),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: contenido),
          ],
        ),
      );
    }

    return Scaffold(
      body: contenido,
      floatingActionButton: _indice == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: _pedirAyuda,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Pedir ayuda'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: [
          for (final (icono, iconoActivo, texto) in destinos)
            NavigationDestination(
              icon: iconoDe(icono, texto),
              selectedIcon: iconoDe(iconoActivo, texto),
              label: texto,
            ),
        ],
      ),
    );
  }
}
