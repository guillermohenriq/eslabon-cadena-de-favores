import 'package:flutter/material.dart';

import '../models/estado_favor.dart';
import '../models/favor.dart';
import '../models/oferta.dart';
import '../models/usuario.dart';
import '../models/valoracion.dart';
import '../services/favor_service.dart';
import '../services/servicio_excepcion.dart';
import '../services/valoracion_service.dart';
import '../utils/formato.dart';
import '../widgets/avatar_usuario.dart';
import '../widgets/boton_carga.dart';
import '../widgets/chip_estado.dart';
import '../widgets/contenedor_adaptable.dart';
import '../widgets/dato_icono.dart';
import '../widgets/dialogos.dart';
import '../widgets/estrellas.dart';
import '../widgets/hoja_valoracion.dart';
import '../widgets/linea_estados.dart';
import '../widgets/tarjeta_oferta.dart';
import '../widgets/vista_estado.dart';
import 'formulario_favor_page.dart';
import 'perfil_page.dart';

/// Pantalla 5: detalle de un favor y todas las acciones de su ciclo:
/// ofrecerse, elegir voluntario, iniciar, confirmar y valorar.
/// Se actualiza en tiempo real con lo que haga la otra persona.
class DetalleFavorPage extends StatefulWidget {
  const DetalleFavorPage({super.key, required this.favorId, required this.yo});

  final String favorId;
  final Usuario yo;

  @override
  State<DetalleFavorPage> createState() => _DetalleFavorPageState();
}

class _DetalleFavorPageState extends State<DetalleFavorPage> {
  final _favorService = FavorService();
  final _valoracionService = ValoracionService();

  late Stream<Favor?> _favor;
  late Stream<List<Oferta>> _ofertas;
  late Stream<List<Valoracion>> _valoraciones;

  /// Nombre de la acción en curso; sirve para mostrar el indicador
  /// en el botón correcto y bloquear los demás.
  String? _accionEnCurso;

  String get _uid => widget.yo.id;

  @override
  void initState() {
    super.initState();
    _crearStreams();
  }

  void _crearStreams() {
    _favor = _favorService.escucharFavor(widget.favorId);
    _ofertas = _favorService.escucharOfertas(widget.favorId);
    _valoraciones = _valoracionService.escucharDeFavor(widget.favorId);
  }

  /// Ejecuta una acción remota mostrando carga, éxito o error.
  Future<void> _ejecutar(
    String accion,
    Future<void> Function() operacion, {
    String? mensajeExito,
  }) async {
    setState(() => _accionEnCurso = accion);
    try {
      await operacion();
      if (mounted && mensajeExito != null) {
        mostrarMensaje(context, mensajeExito);
      }
    } on ServicioExcepcion catch (e) {
      if (mounted) mostrarMensaje(context, e.mensaje, esError: true);
    } finally {
      if (mounted) setState(() => _accionEnCurso = null);
    }
  }

  // ---------------- Acciones ----------------

  Future<void> _ofrecerme(Favor favor) async {
    final mensaje = await pedirMensajeOferta(context, favor.titulo);
    if (mensaje == null) return; // canceló
    await _ejecutar('ofrecer', () async {
      final reputacion = await _valoracionService.obtenerReputacion(_uid);
      await _favorService.ofrecerAyuda(
        favorId: favor.id,
        voluntario: widget.yo,
        mensaje: mensaje,
        reputacion: reputacion,
      );
    }, mensajeExito: 'Te ofreciste. Te avisaremos si te eligen.');
  }

  Future<void> _retirarme(Favor favor) async {
    final ok = await confirmarAccion(
      context,
      titulo: '¿Retirar tu oferta?',
      mensaje:
          '${favor.solicitanteNombre} ya no podrá elegirte para este favor.',
      textoConfirmar: 'Retirar',
      destructiva: true,
    );
    if (!ok) return;
    await _ejecutar(
      'retirar',
      () => _favorService.retirarOferta(favorId: favor.id, voluntarioId: _uid),
      mensajeExito: 'Retiraste tu oferta.',
    );
  }

  Future<void> _elegir(Favor favor, Oferta oferta) async {
    final ok = await confirmarAccion(
      context,
      titulo: '¿Elegir a ${oferta.voluntarioNombre}?',
      mensaje: 'Las demás personas que se ofrecieron serán avisadas. Ya no podrás editar el favor.',
      textoConfirmar: 'Elegir',
    );
    if (!ok) return;
    await _ejecutar(
      'elegir_${oferta.voluntarioId}',
      () => _favorService.elegirVoluntario(
        favorId: favor.id,
        solicitanteId: _uid,
        oferta: oferta,
      ),
      mensajeExito: 'Elegiste a ${oferta.voluntarioNombre}.',
    );
  }

  Future<void> _iniciar(Favor favor) {
    return _ejecutar(
      'iniciar',
      () => _favorService.iniciarFavor(favorId: favor.id, uid: _uid),
      mensajeExito: 'El favor está en proceso.',
    );
  }

  Future<void> _confirmar(Favor favor) async {
    final ok = await confirmarAccion(
      context,
      titulo: '¿El favor se completó?',
      mensaje: 'Cuando ambas personas confirmen, el favor quedará completado.',
      textoConfirmar: 'Sí, se completó',
    );
    if (!ok) return;
    var exito = false;
    var completado = false;
    await _ejecutar('confirmar', () async {
      completado = await _favorService.confirmarCompletado(
        favorId: favor.id,
        uid: _uid,
      );
      exito = true;
    });
    if (!mounted || !exito) return;
    if (!completado) {
      mostrarMensaje(
        context,
        'Confirmaste. Falta que ${favor.nombreDeLaOtra(_uid)} confirme.',
      );
      return;
    }
    final valorarAhora = await celebrarFavorCompletado(context);
    if (valorarAhora && mounted) await _valorar(favor);
  }

  Future<void> _valorar(Favor favor) async {
    final guardado = await mostrarHojaValoracion(
      context,
      nombreValorado: favor.nombreDeLaOtra(_uid),
      alEnviar: (estrellas, comentario) => _valoracionService.valorar(
        favorId: favor.id,
        autor: widget.yo,
        estrellas: estrellas,
        comentario: comentario,
      ),
    );
    if (guardado && mounted) {
      mostrarMensaje(context, '¡Gracias por tu valoración!');
    }
  }

  Future<void> _editar(Favor favor) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FormularioFavorPage(yo: widget.yo, favor: favor),
      ),
    );
  }

  Future<void> _eliminar(Favor favor) async {
    final ok = await confirmarAccion(
      context,
      titulo: '¿Eliminar este favor?',
      mensaje:
          'Se borrará la solicitud y las ofertas recibidas. '
          'Esta acción no se puede deshacer.',
      textoConfirmar: 'Eliminar',
      destructiva: true,
    );
    if (!ok) return;
    setState(() => _accionEnCurso = 'eliminar');
    try {
      await _favorService.eliminarFavor(favor.id);
      if (!mounted) return;
      mostrarMensaje(context, 'El favor fue eliminado.');
      Navigator.pop(context);
    } on ServicioExcepcion catch (e) {
      if (mounted) {
        setState(() => _accionEnCurso = null);
        mostrarMensaje(context, e.mensaje, esError: true);
      }
    }
  }

  void _verPerfil(String usuarioId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PerfilPage(usuarioId: usuarioId, yo: widget.yo),
      ),
    );
  }

  // ---------------- Interfaz ----------------

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Favor?>(
      stream: _favor,
      builder: (context, snapshot) {
        final favor = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Detalle del favor'),
            actions: [
              if (favor != null &&
                  favor.esSolicitante(_uid) &&
                  favor.estado.esEditable) ...[
                IconButton(
                  tooltip: 'Editar',
                  onPressed: _accionEnCurso == null
                      ? () => _editar(favor)
                      : null,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Eliminar',
                  onPressed: _accionEnCurso == null
                      ? () => _eliminar(favor)
                      : null,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ],
          ),
          body: _construirCuerpo(snapshot),
        );
      },
    );
  }

  Widget _construirCuerpo(AsyncSnapshot<Favor?> snapshot) {
    if (snapshot.hasError) {
      return VistaError(
        mensaje: ServicioExcepcion.desde(snapshot.error!).mensaje,
        alReintentar: () => setState(_crearStreams),
      );
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const VistaCargando(mensaje: 'Cargando favor...');
    }
    final favor = snapshot.data;
    if (favor == null) {
      return VistaVacia(
        icono: Icons.link_off_rounded,
        titulo: 'Este favor ya no existe',
        mensaje: 'Es posible que quien lo pidió lo haya eliminado.',
        accion: OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Volver'),
        ),
      );
    }

    final informacion = _construirInformacion(favor);
    final panel = _construirPanel(favor);

    return LayoutBuilder(
      builder: (context, restricciones) {
        // En tablet/escritorio: información a la izquierda y acciones a la derecha.
        if (restricciones.maxWidth >= 900) {
          return ContenedorAdaptable(
            maxAncho: 1200,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [informacion],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(0, 24, 24, 24),
                    children: [panel],
                  ),
                ),
              ],
            ),
          );
        }
        return ContenedorAdaptable(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [informacion, const SizedBox(height: 8), panel],
          ),
        );
      },
    );
  }

  Widget _construirInformacion(Favor favor) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(favor.categoria.icono, color: esquema.primary, size: 20),
            const SizedBox(width: 6),
            Text(
              favor.categoria.etiqueta.toUpperCase(),
              style: TextStyle(
                color: esquema.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                fontSize: 12,
              ),
            ),
            const Spacer(),
            ChipEstado(estado: favor.estado),
          ],
        ),
        const SizedBox(height: 10),
        Text(favor.titulo, style: tema.textTheme.headlineSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            DatoIcono(
              icono: Icons.payments_outlined,
              texto: favor.precioLegible,
              destacado: true,
            ),
            DatoIcono(icono: Icons.place_outlined, texto: favor.zona),
            DatoIcono(
              icono: Icons.schedule_rounded,
              texto: 'Aprox. ${favor.tiempoLegible}',
            ),
            DatoIcono(
              icono: Icons.calendar_today_outlined,
              texto: 'Publicado ${Formato.fechaRelativa(favor.creadoEn)}',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(favor.descripcion, style: tema.textTheme.bodyLarge),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: LineaEstados(estado: favor.estado),
          ),
        ),
        const TituloSeccion(texto: 'Personas'),
        _FilaPersona(
          nombre: favor.solicitanteNombre,
          rol: 'Pidió el favor',
          esYo: favor.esSolicitante(_uid),
          confirmo: favor.estado == EstadoFavor.enProceso
              ? favor.confirmoSolicitante
              : null,
          alTocar: () => _verPerfil(favor.solicitanteId),
        ),
        if (favor.voluntarioId != null) ...[
          const SizedBox(height: 8),
          _FilaPersona(
            nombre: favor.voluntarioNombre ?? 'Voluntario',
            rol: 'Voluntario elegido',
            esYo: favor.esVoluntario(_uid),
            confirmo: favor.estado == EstadoFavor.enProceso
                ? favor.confirmoVoluntario
                : null,
            alTocar: () => _verPerfil(favor.voluntarioId!),
          ),
        ],
        if (favor.estado == EstadoFavor.completado) _construirValoraciones(),
      ],
    );
  }

  /// Panel con la acción que corresponde según el rol y el estado.
  Widget _construirPanel(Favor favor) {
    final esSolicitante = favor.esSolicitante(_uid);
    final ocupado = _accionEnCurso != null;

    Widget accion;
    switch (favor.estado) {
      case EstadoFavor.solicitado:
        if (esSolicitante) {
          accion = const _Indicacion(
            icono: Icons.how_to_reg_outlined,
            texto: 'Revisa a las personas que se ofrecieron y elige a una.',
          );
        } else if (favor.yaSePostulo(_uid)) {
          accion = Column(
            children: [
              _Indicacion(
                icono: Icons.hourglass_top_rounded,
                texto:
                    'Te ofreciste. Espera a que ${favor.solicitanteNombre} elija a su voluntario.',
              ),
              const SizedBox(height: 12),
              BotonCarga(
                texto: 'Retirar mi oferta',
                icono: Icons.undo_rounded,
                contorno: true,
                cargando: _accionEnCurso == 'retirar',
                alPresionar: ocupado ? null : () => _retirarme(favor),
              ),
            ],
          );
        } else {
          accion = Column(
            children: [
              const _Indicacion(
                icono: Icons.volunteer_activism_outlined,
                texto: '¿Puedes ayudar? Ofrécete y espera a que te elijan.',
              ),
              const SizedBox(height: 12),
              BotonCarga(
                texto: 'Ofrecerme para ayudar',
                icono: Icons.front_hand_outlined,
                cargando: _accionEnCurso == 'ofrecer',
                alPresionar: ocupado ? null : () => _ofrecerme(favor),
              ),
            ],
          );
        }
      case EstadoFavor.aceptado:
        if (favor.esParticipante(_uid)) {
          accion = Column(
            children: [
              const _Indicacion(
                icono: Icons.forum_outlined,
                texto: 'Pónganse de acuerdo en los detalles. Cuando empiecen, marquen el favor como iniciado.',
              ),
              const SizedBox(height: 12),
              BotonCarga(
                texto: 'Comenzar favor',
                icono: Icons.play_arrow_rounded,
                cargando: _accionEnCurso == 'iniciar',
                alPresionar: ocupado ? null : () => _iniciar(favor),
              ),
            ],
          );
        } else {
          accion = _mensajeNoParticipante(favor);
        }
      case EstadoFavor.enProceso:
        if (!favor.esParticipante(_uid)) {
          accion = _mensajeNoParticipante(favor);
        } else if (favor.yaConfirmo(_uid)) {
          accion = _Indicacion(
            icono: Icons.hourglass_bottom_rounded,
            texto:
                'Confirmaste que terminó. El favor se completará cuando ${favor.nombreDeLaOtra(_uid)} confirme desde su cuenta.',
          );
        } else {
          accion = Column(
            children: [
              _Indicacion(
                icono: Icons.task_alt_rounded,
                texto: favor.faltaMiConfirmacion(_uid)
                    ? '${favor.nombreDeLaOtra(_uid)} ya confirmó que terminó. Solo falta tu confirmación.'
                    : 'Cuando el favor termine, confírmalo. Ambas personas deben hacerlo.',
              ),
              const SizedBox(height: 12),
              BotonCarga(
                texto: 'Confirmar que se completó',
                icono: Icons.task_alt_rounded,
                cargando: _accionEnCurso == 'confirmar',
                alPresionar: ocupado ? null : () => _confirmar(favor),
              ),
            ],
          );
        }
      case EstadoFavor.completado:
        if (!favor.esParticipante(_uid)) {
          accion = const _Indicacion(
            icono: Icons.celebration_outlined,
            texto:
                'Este favor ya se completó. ¡Un eslabón más en la comunidad!',
          );
        } else if (favor.yaValoro(_uid)) {
          accion = const _Indicacion(
            icono: Icons.favorite_outline_rounded,
            texto: '¡Gracias por valorar! Tu opinión fortalece la comunidad.',
          );
        } else {
          accion = Column(
            children: [
              const _Indicacion(
                icono: Icons.celebration_outlined,
                texto: '¡Favor completado! Cuéntanos cómo te fue.',
              ),
              const SizedBox(height: 12),
              BotonCarga(
                texto: 'Valorar experiencia',
                icono: Icons.star_outline_rounded,
                alPresionar: ocupado ? null : () => _valorar(favor),
              ),
            ],
          );
        }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(padding: const EdgeInsets.all(16), child: accion),
        ),
        _construirOfertas(favor),
      ],
    );
  }

  Widget _mensajeNoParticipante(Favor favor) {
    return _Indicacion(
      icono: Icons.info_outline_rounded,
      texto: favor.yaSePostulo(_uid)
          ? '${favor.solicitanteNombre} eligió a otra persona. ¡Gracias por ofrecerte!'
          : 'Este favor ya tiene un voluntario asignado.',
    );
  }

  Widget _construirOfertas(Favor favor) {
    final esSolicitante = favor.esSolicitante(_uid);
    // Quien no pidió el favor solo ve cuántas personas se ofrecieron.
    if (!esSolicitante) {
      final n = favor.postulantesIds.length;
      if (favor.estado != EstadoFavor.solicitado || n == 0) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: DatoIcono(
          icono: Icons.group_outlined,
          texto: n == 1 ? '1 persona se ofreció' : '$n personas se ofrecieron',
        ),
      );
    }
    if (favor.estado != EstadoFavor.solicitado) return const SizedBox.shrink();

    return StreamBuilder<List<Oferta>>(
      stream: _ofertas,
      builder: (context, snapshot) {
        Widget contenido;
        if (snapshot.hasError) {
          contenido = Text(ServicioExcepcion.desde(snapshot.error!).mensaje);
        } else if (!snapshot.hasData) {
          contenido = const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        } else if (snapshot.data!.isEmpty) {
          contenido = const _Indicacion(
            icono: Icons.notifications_active_outlined,
            texto: 'Aún nadie se ha ofrecido. Te avisaremos en cuanto alguien lo haga.',
          );
        } else {
          contenido = Column(
            children: [
              for (final oferta in snapshot.data!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TarjetaOferta(
                    oferta: oferta,
                    alVerPerfil: () => _verPerfil(oferta.voluntarioId),
                    eligiendo:
                        _accionEnCurso == 'elegir_${oferta.voluntarioId}',
                    alElegir: _accionEnCurso == null
                        ? () => _elegir(favor, oferta)
                        : null,
                  ),
                ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloSeccion(texto: 'Voluntarios disponibles'),
            contenido,
          ],
        );
      },
    );
  }

  Widget _construirValoraciones() {
    return StreamBuilder<List<Valoracion>>(
      stream: _valoraciones,
      builder: (context, snapshot) {
        final valoraciones = snapshot.data ?? const <Valoracion>[];
        if (valoraciones.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloSeccion(texto: 'Valoraciones'),
            for (final v in valoraciones)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: AvatarUsuario(nombre: v.autorNombre),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          v.autorNombre,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      EstrellasFijas(valor: v.estrellas.toDouble(), tamano: 14),
                    ],
                  ),
                  subtitle: Text(v.comentario),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Fila con una persona del favor y, si aplica, si ya confirmó.
class _FilaPersona extends StatelessWidget {
  const _FilaPersona({
    required this.nombre,
    required this.rol,
    required this.esYo,
    required this.alTocar,
    this.confirmo,
  });

  final String nombre;
  final String rol;
  final bool esYo;
  final VoidCallback alTocar;

  /// null cuando no aplica mostrar la confirmación.
  final bool? confirmo;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        onTap: alTocar,
        leading: AvatarUsuario(nombre: nombre),
        title: Text(
          esYo ? '$nombre (tú)' : nombre,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(rol),
        trailing: confirmo == null
            ? const Icon(Icons.chevron_right_rounded)
            : Tooltip(
                message: confirmo! ? 'Ya confirmó' : 'Aún no confirma',
                child: Icon(
                  confirmo!
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: confirmo! ? Colors.green : esquema.outline,
                ),
              ),
      ),
    );
  }
}

/// Texto con ícono que explica al usuario qué sigue.
class _Indicacion extends StatelessWidget {
  const _Indicacion({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, color: Theme.of(context).colorScheme.secondary),
        const SizedBox(width: 12),
        Expanded(child: Text(texto)),
      ],
    );
  }
}
