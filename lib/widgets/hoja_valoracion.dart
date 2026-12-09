import 'package:flutter/material.dart';

import '../utils/validadores.dart';
import 'boton_carga.dart';
import 'campo_texto.dart';
import 'estrellas.dart';

/// Hoja inferior para valorar a la otra persona del favor.
/// [alEnviar] hace el guardado; si lanza un error, se muestra aquí mismo.
/// Devuelve true si la valoración se guardó.
Future<bool> mostrarHojaValoracion(
  BuildContext context, {
  required String nombreValorado,
  required Future<void> Function(int estrellas, String comentario) alEnviar,
}) async {
  final resultado = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) =>
        _HojaValoracion(nombreValorado: nombreValorado, alEnviar: alEnviar),
  );
  return resultado ?? false;
}

class _HojaValoracion extends StatefulWidget {
  const _HojaValoracion({required this.nombreValorado, required this.alEnviar});

  final String nombreValorado;
  final Future<void> Function(int estrellas, String comentario) alEnviar;

  @override
  State<_HojaValoracion> createState() => _HojaValoracionState();
}

class _HojaValoracionState extends State<_HojaValoracion> {
  final _formulario = GlobalKey<FormState>();
  final _comentario = TextEditingController();
  int _estrellas = 0;
  bool _enviando = false;
  String? _error;

  static const _textos = [
    '',
    'Mala',
    'Regular',
    'Buena',
    'Muy buena',
    '¡Excelente!',
  ];

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final formularioValido = _formulario.currentState!.validate();
    if (_estrellas == 0) {
      setState(() => _error = 'Elige cuántas estrellas das.');
      return;
    }
    if (!formularioValido) return;

    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await widget.alEnviar(_estrellas, _comentario.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Padding(
      // Sube la hoja cuando aparece el teclado.
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _formulario,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '¿Cómo fue tu experiencia con ${widget.nombreValorado}?',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              SelectorEstrellas(
                valor: _estrellas,
                alCambiar: (v) => setState(() {
                  _estrellas = v;
                  _error = null;
                }),
              ),
              Text(
                _textos[_estrellas],
                style: TextStyle(
                  color: esquema.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              CampoTexto(
                controlador: _comentario,
                etiqueta: 'Comentario',
                pista: 'Ej. Muy puntual y amable, ¡gracias!',
                lineas: 4,
                maxCaracteres: 300,
                validador: Validadores.comentario,
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: esquema.error)),
              ],
              const SizedBox(height: 16),
              BotonCarga(
                texto: 'Enviar valoración',
                icono: Icons.send_rounded,
                cargando: _enviando,
                alPresionar: _enviar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
