import 'package:flutter/material.dart';

import '../models/estado_favor.dart';
import '../models/favor.dart';
import '../models/usuario.dart';
import '../services/avisos_favores_service.dart';
import '../services/favor_service.dart';
import '../services/servicio_excepcion.dart';
import '../widgets/contenedor_adaptable.dart';
import '../widgets/icono_con_pendientes.dart';
import '../widgets/tarjeta_favor.dart';
import '../widgets/vista_estado.dart';
import 'detalle_favor_page.dart';

/// Pantalla 3: favores que pedí y favores en los que me ofrecí.
/// Cada tarjeta indica qué acción falta (elegir, confirmar, valorar...).
class MisFavoresPage extends StatefulWidget {
  const MisFavoresPage({super.key, required this.yo, required this.avisos});

  final Usuario yo;

  /// Da el número de favores pendientes de cada pestaña.
  final AvisosFavoresService avisos;

  @override
  State<MisFavoresPage> createState() => _MisFavoresPageState();
}

class _MisFavoresPageState extends State<MisFavoresPage> {
  final _favorService = FavorService();
  late Stream<List<Favor>> _solicitados;
  late Stream<List<Favor>> _ofrecidos;

  @override
  void initState() {
    super.initState();
    _crearStreams();
  }

  void _crearStreams() {
    _solicitados = _favorService.escucharSolicitadosPor(widget.yo.id);
    _ofrecidos = _favorService.escucharPostulacionesDe(widget.yo.id);
  }

  /// Texto que le dice al usuario qué le toca hacer en cada favor.
  String? _notaPara(Favor favor) {
    final uid = widget.yo.id;
    switch (favor.estado) {
      case EstadoFavor.solicitado:
        if (favor.esSolicitante(uid)) {
          final n = favor.postulantesIds.length;
          if (n == 0) return null;
          return n == 1
              ? '1 voluntario espera tu respuesta'
              : '$n voluntarios esperan tu respuesta';
        }
        return 'Esperando respuesta del solicitante';
      case EstadoFavor.aceptado:
        if (favor.esVoluntario(uid)) return '¡Te eligieron! Coordina el favor';
        if (favor.esSolicitante(uid)) return 'Listo para comenzar';
        return 'Eligieron a otra persona';
      case EstadoFavor.enProceso:
        if (!favor.esParticipante(uid)) return 'Eligieron a otra persona';
        final otra = favor.nombreDeLaOtra(uid);
        if (favor.yaConfirmo(uid)) return 'Falta que $otra confirme';
        if (favor.faltaMiConfirmacion(uid)) {
          return '$otra ya confirmó. ¡Falta tu confirmación!';
        }
        return 'Confirma cuando termine';
      case EstadoFavor.completado:
        if (!favor.esParticipante(uid)) return null;
        return favor.yaValoro(uid) ? null : 'Falta tu valoración';
    }
  }

  void _abrir(Favor favor) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetalleFavorPage(favorId: favor.id, yo: widget.yo),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis favores'),
          bottom: TabBar(
            tabs: [
              Tab(
                icon: IconoConPendientes(
                  pendientes: widget.avisos.pendientesPedidos,
                  icono: Icons.campaign_outlined,
                ),
                text: 'Pedí ayuda',
              ),
              Tab(
                icon: IconoConPendientes(
                  pendientes: widget.avisos.pendientesOfrecidos,
                  icono: Icons.handshake_outlined,
                ),
                text: 'Me ofrecí',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _construirLista(
              stream: _solicitados,
              vacia: const VistaVacia(
                icono: Icons.campaign_outlined,
                titulo: 'No has pedido ayuda',
                mensaje: 'Cuando publiques una solicitud aparecerá aquí con su estado.',
              ),
            ),
            _construirLista(
              stream: _ofrecidos,
              vacia: const VistaVacia(
                icono: Icons.handshake_outlined,
                titulo: 'Aún no te has ofrecido',
                mensaje: 'Explora los favores de tu zona y ofrece tu ayuda a alguien.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirLista({
    required Stream<List<Favor>> stream,
    required Widget vacia,
  }) {
    return StreamBuilder<List<Favor>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return VistaError(
            mensaje: ServicioExcepcion.desde(snapshot.error!).mensaje,
            alReintentar: () => setState(_crearStreams),
          );
        }
        if (!snapshot.hasData) return const VistaCargando();
        final favores = snapshot.data!;
        if (favores.isEmpty) return vacia;
        return CuadriculaAdaptable(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          cantidad: favores.length,
          constructor: (context, i) => TarjetaFavor(
            favor: favores[i],
            uidActual: widget.yo.id,
            nota: _notaPara(favores[i]),
            alTocar: () => _abrir(favores[i]),
          ),
        );
      },
    );
  }
}
