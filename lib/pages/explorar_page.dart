import 'package:flutter/material.dart';

import '../models/categoria_favor.dart';
import '../models/estado_favor.dart';
import '../models/favor.dart';
import '../models/usuario.dart';
import '../models/zonas.dart';
import '../services/favor_service.dart';
import '../services/preferencias_service.dart';
import '../services/servicio_excepcion.dart';
import '../utils/formato.dart';
import '../widgets/contenedor_adaptable.dart';
import '../widgets/tarjeta_favor.dart';
import '../widgets/vista_estado.dart';
import 'detalle_favor_page.dart';

enum _Orden { recientes, antiguos, masCortos, mejorPrecio }

/// Pantalla 2: lista de favores con búsqueda, filtros y orden.
class ExplorarPage extends StatefulWidget {
  const ExplorarPage({super.key, required this.yo});

  final Usuario yo;

  @override
  State<ExplorarPage> createState() => _ExplorarPageState();
}

class _ExplorarPageState extends State<ExplorarPage> {
  final _favorService = FavorService();
  final _prefs = PreferenciasService.instancia;
  final _busqueda = TextEditingController();

  late Stream<List<Favor>> _favores;

  // Zona y categoría se recuerdan con SharedPreferences.
  late CategoriaFavor? _categoria = _prefs.categoriaFiltro;
  late String? _zona = _prefs.zonaFiltro;
  EstadoFavor? _estado = EstadoFavor.solicitado;
  _Orden _orden = _Orden.recientes;

  @override
  void initState() {
    super.initState();
    _favores = _favorService.escucharTodos();
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  bool get _hayFiltros =>
      _categoria != null ||
      _zona != null ||
      _estado != null ||
      _busqueda.text.isNotEmpty;

  void _cambiarCategoria(CategoriaFavor? categoria) {
    setState(() => _categoria = categoria);
    _prefs.guardarFiltros(zona: _zona, categoria: _categoria);
  }

  void _cambiarZona(String? zona) {
    setState(() => _zona = zona);
    _prefs.guardarFiltros(zona: _zona, categoria: _categoria);
  }

  void _limpiarFiltros() {
    _busqueda.clear();
    setState(() {
      _categoria = null;
      _zona = null;
      _estado = null;
    });
    _prefs.guardarFiltros();
  }

  List<Favor> _filtrar(List<Favor> todos) {
    final texto = Formato.normalizar(_busqueda.text);
    final resultado = todos.where((f) {
      if (_categoria != null && f.categoria != _categoria) return false;
      if (_zona != null && f.zona != _zona) return false;
      if (_estado != null && f.estado != _estado) return false;
      if (texto.isNotEmpty &&
          !Formato.normalizar('${f.titulo} ${f.descripcion}').contains(texto)) {
        return false;
      }
      return true;
    }).toList();

    switch (_orden) {
      case _Orden.recientes:
        break; // Ya vienen ordenados desde Firestore.
      case _Orden.antiguos:
        resultado.sort((a, b) => a.creadoEn.compareTo(b.creadoEn));
      case _Orden.masCortos:
        resultado.sort(
          (a, b) => a.tiempoEstimadoMin.compareTo(b.tiempoEstimadoMin),
        );
      case _Orden.mejorPrecio:
        resultado.sort((a, b) => b.precio.compareTo(a.precio));
    }
    return resultado;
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
    final primerNombre = widget.yo.nombre.split(' ').first;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hola, $primerNombre'),
            Text(
              '¿A quién ayudamos hoy?',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _construirFiltros(),
          Expanded(
            child: StreamBuilder<List<Favor>>(
              stream: _favores,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return VistaError(
                    mensaje: ServicioExcepcion.desde(snapshot.error!).mensaje,
                    alReintentar: () => setState(
                      () => _favores = _favorService.escucharTodos(),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const VistaCargando(mensaje: 'Buscando favores...');
                }
                final todos = snapshot.data!;
                if (todos.isEmpty) {
                  return const VistaVacia(
                    icono: Icons.volunteer_activism_outlined,
                    titulo: 'Aún no hay solicitudes',
                    mensaje: 'Sé el primer eslabón: toca "Pedir ayuda" para publicar lo que necesitas.',
                  );
                }
                final favores = _filtrar(todos);
                if (favores.isEmpty) {
                  return VistaVacia(
                    icono: Icons.search_off_rounded,
                    titulo: 'Sin resultados',
                    mensaje: 'No encontramos favores con estos filtros. Prueba con otra zona o categoría.',
                    accion: OutlinedButton.icon(
                      onPressed: _limpiarFiltros,
                      icon: const Icon(Icons.filter_alt_off_outlined),
                      label: const Text('Limpiar filtros'),
                    ),
                  );
                }
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          favores.length == 1
                              ? '1 favor encontrado'
                              : '${favores.length} favores encontrados',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                    ),
                    Expanded(
                      child: CuadriculaAdaptable(
                        cantidad: favores.length,
                        constructor: (context, i) => TarjetaFavor(
                          favor: favores[i],
                          uidActual: widget.yo.id,
                          alTocar: () => _abrir(favores[i]),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirFiltros() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _busqueda,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por título o descripción',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _busqueda.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Borrar búsqueda',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(_busqueda.clear),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          // Categorías en una fila desplazable.
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chipCategoria(null, 'Todas', Icons.apps_rounded),
                for (final c in CategoriaFavor.values)
                  _chipCategoria(c, c.etiqueta, c.icono),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MenuFiltro(
                icono: Icons.place_outlined,
                etiqueta: _zona ?? 'Todas las zonas',
                activo: _zona != null,
                opciones: {
                  '': 'Todas las zonas',
                  for (final z in zonasDisponibles) z: z,
                },
                alElegir: (v) => _cambiarZona(v.isEmpty ? null : v),
              ),
              _MenuFiltro(
                icono: Icons.flag_outlined,
                etiqueta: _estado?.etiqueta ?? 'Todos los estados',
                activo: _estado != null,
                opciones: {
                  '': 'Todos los estados',
                  for (final e in EstadoFavor.values) e.name: e.etiqueta,
                },
                alElegir: (v) => setState(
                  () => _estado = v.isEmpty ? null : EstadoFavor.desdeNombre(v),
                ),
              ),
              _MenuFiltro(
                icono: Icons.sort_rounded,
                etiqueta: switch (_orden) {
                  _Orden.recientes => 'Más recientes',
                  _Orden.antiguos => 'Más antiguos',
                  _Orden.masCortos => 'Más rápidos',
                  _Orden.mejorPrecio => 'Mejor precio',
                },
                activo: false,
                opciones: const {
                  'recientes': 'Más recientes',
                  'antiguos': 'Más antiguos',
                  'masCortos': 'Más rápidos primero',
                },
                alElegir: (v) =>
                    setState(() => _orden = _Orden.values.byName(v)),
              ),
              if (_hayFiltros)
                TextButton.icon(
                  onPressed: _limpiarFiltros,
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Limpiar'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chipCategoria(
    CategoriaFavor? categoria,
    String texto,
    IconData icono,
  ) {
    final seleccionada = _categoria == categoria;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: Icon(icono, size: 18),
        label: Text(texto),
        selected: seleccionada,
        showCheckmark: false,
        onSelected: (_) => _cambiarCategoria(categoria),
      ),
    );
  }
}

/// Botón con forma de chip que despliega un menú de opciones.
/// La opción con clave vacía ('') significa "sin filtro".
class _MenuFiltro extends StatelessWidget {
  const _MenuFiltro({
    required this.icono,
    required this.etiqueta,
    required this.activo,
    required this.opciones,
    required this.alElegir,
  });

  final IconData icono;
  final String etiqueta;
  final bool activo;
  final Map<String, String> opciones;
  final ValueChanged<String> alElegir;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return PopupMenuButton<String>(
      tooltip: 'Cambiar filtro',
      onSelected: alElegir,
      itemBuilder: (_) => [
        for (final entrada in opciones.entries)
          PopupMenuItem(value: entrada.key, child: Text(entrada.value)),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: activo ? esquema.secondaryContainer : null,
          border: Border.all(
            color: activo ? esquema.secondary : esquema.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 18),
            const SizedBox(width: 6),
            Text(etiqueta, style: const TextStyle(fontWeight: FontWeight.w600)),
            const Icon(Icons.arrow_drop_down_rounded),
          ],
        ),
      ),
    );
  }
}
