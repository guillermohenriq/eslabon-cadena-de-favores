import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/categoria_favor.dart';
import '../models/estado_favor.dart';
import '../models/favor.dart';
import '../models/usuario.dart';
import '../models/zonas.dart';
import '../services/favor_service.dart';
import '../services/servicio_excepcion.dart';
import '../utils/formato.dart';
import '../utils/validadores.dart';
import '../widgets/boton_carga.dart';
import '../widgets/campo_texto.dart';
import '../widgets/contenedor_adaptable.dart';
import '../widgets/dato_icono.dart';
import '../widgets/dialogos.dart';

/// Pantalla 4: crear un favor nuevo o editar uno existente.
class FormularioFavorPage extends StatefulWidget {
  const FormularioFavorPage({super.key, required this.yo, this.favor});

  final Usuario yo;

  /// Si se recibe un favor, la pantalla funciona en modo edición.
  final Favor? favor;

  @override
  State<FormularioFavorPage> createState() => _FormularioFavorPageState();
}

class _FormularioFavorPageState extends State<FormularioFavorPage> {
  late final _favorService = FavorService();
  final _formulario = GlobalKey<FormState>();

  late final _titulo = TextEditingController(text: widget.favor?.titulo);
  late final _descripcion = TextEditingController(
    text: widget.favor?.descripcion,
  );
  late final _tiempo = TextEditingController(
    text: widget.favor?.tiempoEstimadoMin.toString() ?? '30',
  );

  late final _precio = TextEditingController(
    text: widget.favor?.precio.toString(),
  );

  late CategoriaFavor? _categoria = widget.favor?.categoria;
  late String _zona =
      widget.favor?.zona ??
      (zonasDisponibles.contains(widget.yo.zona)
          ? widget.yo.zona
          : zonasDisponibles.first);

  bool _guardando = false;
  bool _hayCambios = false;

  static const _tiemposRapidos = [15, 30, 60, 120];
  static const _preciosRapidos = [0, 50, 100, 200];

  bool get _esEdicion => widget.favor != null;

  @override
  void dispose() {
    _titulo.dispose();
    _descripcion.dispose();
    _tiempo.dispose();
    _precio.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) {
      mostrarMensaje(
        context,
        'Revisa los campos marcados en rojo.',
        esError: true,
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      final minutos = int.parse(_tiempo.text.trim());
      final precio = int.parse(_precio.text.trim());
      if (_esEdicion) {
        await _favorService.actualizarFavor(
          widget.favor!.copyWith(
            titulo: _titulo.text.trim(),
            descripcion: _descripcion.text.trim(),
            categoria: _categoria,
            zona: _zona,
            tiempoEstimadoMin: minutos,
            precio: precio,
          ),
        );
      } else {
        await _favorService.crearFavor(
          Favor(
            id: '',
            titulo: _titulo.text.trim(),
            descripcion: _descripcion.text.trim(),
            categoria: _categoria!,
            zona: _zona,
            tiempoEstimadoMin: minutos,
            precio: precio,
            estado: EstadoFavor.solicitado,
            solicitanteId: widget.yo.id,
            solicitanteNombre: widget.yo.nombre,
            creadoEn: DateTime.now(),
          ),
        );
      }
      if (!mounted) return;
      mostrarMensaje(
        context,
        _esEdicion
            ? 'Cambios guardados.'
            : '¡Solicitud publicada! Te avisaremos cuando alguien se ofrezca.',
      );
      _hayCambios = false;
      Navigator.pop(context, true);
    } on ServicioExcepcion catch (e) {
      if (mounted) mostrarMensaje(context, e.mensaje, esError: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  /// Evita perder lo escrito si el usuario sale por accidente.
  Future<void> _confirmarSalida() async {
    final salir = await confirmarAccion(
      context,
      titulo: '¿Descartar cambios?',
      mensaje: 'Lo que escribiste no se guardará.',
      textoConfirmar: 'Descartar',
      destructiva: true,
    );
    if (salir && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hayCambios || _guardando,
      onPopInvokedWithResult: (seCerro, _) {
        if (!seCerro) _confirmarSalida();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_esEdicion ? 'Editar favor' : 'Pedir ayuda'),
        ),
        body: Form(
          key: _formulario,
          onChanged: () {
            if (!_hayCambios) setState(() => _hayCambios = true);
          },
          child: ContenedorAdaptable(
            maxAncho: 680,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                const TituloSeccion(texto: '¿Qué necesitas?'),
                CampoTexto(
                  controlador: _titulo,
                  etiqueta: 'Título',
                  pista: 'Ej. Ayuda para subir un mueble',
                  icono: Icons.title_rounded,
                  maxCaracteres: 60,
                  validador: Validadores.titulo,
                  accionTeclado: TextInputAction.next,
                ),
                const SizedBox(height: 8),
                CampoTexto(
                  controlador: _descripcion,
                  etiqueta: 'Descripción',
                  pista: 'Cuenta los detalles: qué, cuándo y si necesitas algo especial.',
                  lineas: 5,
                  maxCaracteres: 500,
                  validador: Validadores.descripcion,
                ),
                const TituloSeccion(texto: 'Categoría'),
                FormField<CategoriaFavor>(
                  initialValue: _categoria,
                  // Quita el error en cuanto se elige una categoría.
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) => v == null ? 'Elige una categoría.' : null,
                  builder: (campo) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in CategoriaFavor.values)
                            ChoiceChip(
                              avatar: Icon(c.icono, size: 18),
                              label: Text(c.etiqueta),
                              showCheckmark: false,
                              selected: _categoria == c,
                              onSelected: (_) {
                                setState(() => _categoria = c);
                                campo.didChange(c);
                              },
                            ),
                        ],
                      ),
                      if (campo.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, left: 12),
                          child: Text(
                            campo.errorText!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const TituloSeccion(texto: '¿Dónde y cuánto tiempo?'),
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
                const SizedBox(height: 16),
                TextFormField(
                  controller: _tiempo,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: Validadores.tiempoEstimado,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Tiempo estimado',
                    suffixText: 'minutos',
                    prefixIcon: Icon(Icons.schedule_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final minutos in _tiemposRapidos)
                      ChoiceChip(
                        label: Text(
                          minutos < 60 ? '$minutos min' : '${minutos ~/ 60} h',
                        ),
                        selected: _tiempo.text == '$minutos',
                        onSelected: (_) {
                          setState(() {
                            _tiempo.text = '$minutos';
                            _hayCambios = true;
                          });
                        },
                      ),
                  ],
                ),
                const TituloSeccion(texto: '¿Cuánto ofreces?'),
                TextFormField(
                  controller: _precio,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: Validadores.precio,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Precio del favor',
                    suffixText: 'lempiras',
                    helperText: 'Lo pagas directamente a quien te ayude.',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final precio in _preciosRapidos)
                      ChoiceChip(
                        label: Text(Formato.precio(precio)),
                        selected: _precio.text == '$precio',
                        onSelected: (_) {
                          setState(() {
                            _precio.text = '$precio';
                            _hayCambios = true;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 32),
                BotonCarga(
                  texto: _esEdicion ? 'Guardar cambios' : 'Publicar solicitud',
                  icono: _esEdicion ? Icons.save_outlined : Icons.send_rounded,
                  cargando: _guardando,
                  alPresionar: _guardar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
