import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/favor.dart';
import '../models/reputacion.dart';
import '../models/usuario.dart';
import '../models/valoracion.dart';
import '../models/zonas.dart';
import '../services/auth_service.dart';
import '../services/favor_service.dart';
import '../services/notificacion_service.dart';
import '../services/preferencias_service.dart';
import '../services/push_service.dart';
import '../services/servicio_excepcion.dart';
import '../services/usuario_service.dart';
import '../services/valoracion_service.dart';
import '../utils/formato.dart';
import '../utils/validadores.dart';
import '../widgets/avatar_usuario.dart';
import '../widgets/contenedor_adaptable.dart';
import '../widgets/dato_icono.dart';
import '../widgets/dialogos.dart';
import '../widgets/estrellas.dart';
import '../widgets/tarjeta_insignia.dart';
import '../widgets/vista_estado.dart';
import 'detalle_favor_page.dart';

/// Pantalla 6: perfil de una persona con su reputación, insignias,
/// favores realizados y valoraciones. Si es el perfil propio,
/// también muestra los ajustes (tema, avisos, cerrar sesión).
class PerfilPage extends StatefulWidget {
  const PerfilPage({super.key, required this.usuarioId, required this.yo});

  final String usuarioId;
  final Usuario yo;

  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage> {
  final _usuarioService = UsuarioService();
  final _favorService = FavorService();
  final _valoracionService = ValoracionService();
  final _prefs = PreferenciasService.instancia;

  late Stream<Usuario?> _usuario;
  late Stream<List<Favor>> _realizados;
  late Stream<List<Valoracion>> _valoraciones;

  bool get _esPropio => widget.usuarioId == widget.yo.id;

  @override
  void initState() {
    super.initState();
    _crearStreams();
  }

  void _crearStreams() {
    _usuario = _usuarioService.escucharUsuario(widget.usuarioId);
    _realizados = _favorService.escucharRealizadosPor(widget.usuarioId);
    _valoraciones = _valoracionService.escucharRecibidas(widget.usuarioId);
  }

  // ---------------- Acciones del perfil propio ----------------

  Future<void> _editarPerfil(Usuario usuario) async {
    final guardado = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogoEditarPerfil(usuario: usuario),
    );
    if (guardado == true && mounted) {
      mostrarMensaje(context, 'Perfil actualizado.');
    }
  }

  Future<void> _cambiarAvisos(bool activar) async {
    if (activar) {
      // En web este permiso solo se puede pedir después de un toque.
      final concedido = await NotificacionService.instancia.solicitarPermiso();
      if (!concedido && mounted) {
        mostrarMensaje(
          context,
          kIsWeb
              ? 'El navegador no dio permiso. Verás los avisos dentro de la app.'
              : 'Sin permiso del sistema. Verás los avisos dentro de la app.',
        );
      }
    }
    await _prefs.cambiarNotificaciones(activar);
    if (mounted) setState(() {});
    // Los push de Firebase siguen el mismo interruptor.
    activar
        ? await PushService.instancia.activar(widget.yo.zona)
        : await PushService.instancia.desactivar();
  }

  /// El código se pega en la consola de Firebase para enviar una prueba.
  Future<void> _copiarIdDispositivo(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (mounted) mostrarMensaje(context, 'Código copiado.');
  }

  Future<void> _cerrarSesion() async {
    final ok = await confirmarAccion(
      context,
      titulo: '¿Cerrar sesión?',
      mensaje: 'Dejarás de recibir avisos de tus favores en este dispositivo.',
      textoConfirmar: 'Cerrar sesión',
    );
    if (!ok) return;
    // Con un límite de tiempo: sin internet también se puede salir.
    await PushService.instancia.desactivar().timeout(
      const Duration(seconds: 4),
      onTimeout: () {},
    );
    await AuthService().cerrarSesion();
  }

  void _abrirFavor(Favor favor) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetalleFavorPage(favorId: favor.id, yo: widget.yo),
      ),
    );
  }

  // ---------------- Interfaz ----------------

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Usuario?>(
      stream: _usuario,
      builder: (context, snapshot) {
        final usuario = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(_esPropio ? 'Mi perfil' : 'Perfil'),
            actions: [
              if (_esPropio && usuario != null)
                IconButton(
                  tooltip: 'Editar perfil',
                  onPressed: () => _editarPerfil(usuario),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          body: _construirCuerpo(snapshot),
        );
      },
    );
  }

  Widget _construirCuerpo(AsyncSnapshot<Usuario?> snapshot) {
    if (snapshot.hasError) {
      return VistaError(
        mensaje: ServicioExcepcion.desde(snapshot.error!).mensaje,
        alReintentar: () => setState(_crearStreams),
      );
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const VistaCargando(mensaje: 'Cargando perfil...');
    }
    final usuario = snapshot.data;
    if (usuario == null) {
      return const VistaVacia(
        icono: Icons.person_off_outlined,
        titulo: 'Perfil no encontrado',
        mensaje: 'Esta persona ya no forma parte de la comunidad.',
      );
    }

    // Dos streams anidados: favores realizados y valoraciones recibidas.
    return StreamBuilder<List<Favor>>(
      stream: _realizados,
      builder: (context, snapRealizados) {
        return StreamBuilder<List<Valoracion>>(
          stream: _valoraciones,
          builder: (context, snapValoraciones) {
            final error = snapRealizados.error ?? snapValoraciones.error;
            if (error != null) {
              return VistaError(
                mensaje: ServicioExcepcion.desde(error).mensaje,
                alReintentar: () => setState(_crearStreams),
              );
            }
            if (!snapRealizados.hasData || !snapValoraciones.hasData) {
              return const VistaCargando(mensaje: 'Calculando reputación...');
            }
            final realizados = snapRealizados.data!;
            final valoraciones = snapValoraciones.data!;
            final reputacion = Reputacion.calcular(
              favoresRealizados: realizados.length,
              valoraciones: valoraciones,
            );
            return _construirContenido(
              usuario,
              reputacion,
              realizados,
              valoraciones,
            );
          },
        );
      },
    );
  }

  Widget _construirContenido(
    Usuario usuario,
    Reputacion reputacion,
    List<Favor> realizados,
    List<Valoracion> valoraciones,
  ) {
    final resumen = [
      _encabezado(usuario),
      const SizedBox(height: 20),
      _estadisticas(reputacion),
      const TituloSeccion(texto: 'Insignias'),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final insignia in Insignia.todas)
            TarjetaInsignia(
              insignia: insignia,
              obtenida: insignia.seCumple(reputacion),
            ),
        ],
      ),
      if (_esPropio) ..._ajustes(),
    ];
    final historial = [
      TituloSeccion(texto: 'Favores realizados (${realizados.length})'),
      if (realizados.isEmpty)
        _textoVacio(
          _esPropio
              ? 'Cuando completes un favor como voluntario aparecerá aquí.'
              : 'Todavía no ha completado favores como voluntario.',
        )
      else
        for (final favor in realizados) _filaRealizado(favor),
      TituloSeccion(texto: 'Lo que dice la comunidad (${valoraciones.length})'),
      if (valoraciones.isEmpty)
        _textoVacio('Aún no hay valoraciones.')
      else
        for (final v in valoraciones) _filaValoracion(v),
    ];

    return LayoutBuilder(
      builder: (context, restricciones) {
        if (restricciones.maxWidth >= 900) {
          return ContenedorAdaptable(
            maxAncho: 1200,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: resumen,
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(0, 8, 24, 24),
                    children: historial,
                  ),
                ),
              ],
            ),
          );
        }
        return ContenedorAdaptable(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [...resumen, ...historial],
          ),
        );
      },
    );
  }

  Widget _encabezado(Usuario usuario) {
    final tema = Theme.of(context);
    return Row(
      children: [
        AvatarUsuario(nombre: usuario.nombre, radio: 40),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(usuario.nombre, style: tema.textTheme.headlineSmall),
              const SizedBox(height: 4),
              DatoIcono(icono: Icons.place_outlined, texto: usuario.zona),
              if (usuario.creadoEn != null)
                DatoIcono(
                  icono: Icons.event_outlined,
                  texto: 'Miembro desde ${Formato.mesYAnio(usuario.creadoEn!)}',
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _estadisticas(Reputacion r) {
    return Row(
      children: [
        Expanded(
          child: _Estadistica(
            valor: '${r.favoresRealizados}',
            etiqueta: 'Favores\nrealizados',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Estadistica(
            valor: r.totalValoraciones == 0
                ? '—'
                : r.promedioEstrellas.toStringAsFixed(1),
            etiqueta: 'Promedio\nde estrellas',
            extra: r.totalValoraciones == 0
                ? null
                : EstrellasFijas(valor: r.promedioEstrellas, tamano: 14),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Estadistica(
            valor: '${r.totalValoraciones}',
            etiqueta: 'Valoraciones\nrecibidas',
          ),
        ),
      ],
    );
  }

  List<Widget> _ajustes() {
    final esquema = Theme.of(context).colorScheme;
    return [
      const TituloSeccion(texto: 'Ajustes'),
      Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tema de la app',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: _prefs.modoTema,
                    builder: (context, modo, _) => SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined),
                          label: Text('Claro'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_outlined),
                          label: Text('Sistema'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined),
                          label: Text('Oscuro'),
                        ),
                      ],
                      selected: {modo},
                      onSelectionChanged: (s) =>
                          _prefs.cambiarModoTema(s.first),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Avisos de actividad'),
              subtitle: const Text(
                'Cuando alguien se ofrezca, te elijan o falte confirmar.',
              ),
              value: _prefs.notificacionesActivas,
              onChanged: _cambiarAvisos,
            ),
            // Solo aparece si el dispositivo está registrado en Firebase.
            ValueListenableBuilder<String?>(
              valueListenable: PushService.instancia.idDispositivo,
              builder: (context, id, _) => id == null
                  ? const SizedBox.shrink()
                  : ListTile(
                      leading: const Icon(Icons.phonelink_ring_outlined),
                      title: const Text('Código del dispositivo'),
                      subtitle: const Text(
                        'Cópialo para enviar una notificación de prueba '
                        'desde Firebase.',
                      ),
                      trailing: const Icon(Icons.copy_rounded),
                      onTap: () => _copiarIdDispositivo(id),
                    ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: esquema.error),
              title: Text(
                'Cerrar sesión',
                style: TextStyle(color: esquema.error),
              ),
              onTap: _cerrarSesion,
            ),
          ],
        ),
      ),
    ];
  }

  Widget _filaRealizado(Favor favor) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => _abrirFavor(favor),
        leading: CircleAvatar(
          backgroundColor: esquema.secondaryContainer,
          child: Icon(
            favor.categoria.icono,
            color: esquema.onSecondaryContainer,
          ),
        ),
        title: Text(favor.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          'Ayudó a ${favor.solicitanteNombre} · '
          '${Formato.fechaCorta(favor.completadoEn ?? favor.creadoEn)}',
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }

  Widget _filaValoracion(Valoracion v) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarUsuario(nombre: v.autorNombre, radio: 16),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    v.autorNombre,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                EstrellasFijas(valor: v.estrellas.toDouble(), tamano: 16),
              ],
            ),
            const SizedBox(height: 8),
            Text(v.comentario),
            const SizedBox(height: 6),
            Text(
              '${v.autorFueVoluntario ? 'Le ayudó en' : 'Recibió su ayuda en'} '
              '«${v.favorTitulo}» · ${Formato.fechaRelativa(v.creadoEn)}',
              style: TextStyle(fontSize: 12, color: esquema.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _textoVacio(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        texto,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _Estadistica extends StatelessWidget {
  const _Estadistica({required this.valor, required this.etiqueta, this.extra});

  final String valor;
  final String etiqueta;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Text(
              valor,
              style: tema.textTheme.headlineMedium?.copyWith(
                color: tema.colorScheme.primary,
              ),
            ),
            ?extra,
            const SizedBox(height: 4),
            Text(
              etiqueta,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Diálogo para editar nombre y zona del perfil propio.
class _DialogoEditarPerfil extends StatefulWidget {
  const _DialogoEditarPerfil({required this.usuario});

  final Usuario usuario;

  @override
  State<_DialogoEditarPerfil> createState() => _DialogoEditarPerfilState();
}

class _DialogoEditarPerfilState extends State<_DialogoEditarPerfil> {
  final _formulario = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.usuario.nombre);
  late String _zona = zonasDisponibles.contains(widget.usuario.zona)
      ? widget.usuario.zona
      : zonasDisponibles.first;
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await UsuarioService().actualizarPerfil(
        uid: widget.usuario.id,
        nombre: _nombre.text,
        zona: _zona,
      );
      if (mounted) Navigator.pop(context, true);
    } on ServicioExcepcion catch (e) {
      if (mounted) {
        setState(() => _guardando = false);
        mostrarMensaje(context, e.mensaje, esError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar perfil'),
      content: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nombre,
              validator: Validadores.nombre,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _zona,
              decoration: const InputDecoration(
                labelText: 'Zona',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              items: [
                for (final zona in zonasDisponibles)
                  DropdownMenuItem(value: zona, child: Text(zona)),
              ],
              onChanged: (v) => setState(() => _zona = v ?? _zona),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _guardando ? null : _guardar,
          child: _guardando
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }
}
