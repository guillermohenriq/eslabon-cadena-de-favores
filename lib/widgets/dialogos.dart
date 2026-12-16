import 'package:flutter/material.dart';

import '../utils/validadores.dart';
import 'animacion_lottie.dart';

/// Muestra un mensaje breve en la parte inferior de la pantalla.
void mostrarMensaje(
  BuildContext context,
  String texto, {
  bool esError = false,
}) {
  final esquema = Theme.of(context).colorScheme;
  final colorTexto = esError ? esquema.onError : esquema.onInverseSurface;
  ScaffoldMessenger.of(context)
    // Quita también los mensajes en cola para no mostrar avisos viejos.
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        backgroundColor: esError ? esquema.error : null,
        content: Row(
          children: [
            Icon(
              esError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline,
              color: colorTexto,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(texto, style: TextStyle(color: colorTexto)),
            ),
          ],
        ),
      ),
    );
}

/// Pide confirmación antes de una acción importante.
/// Devuelve true solo si el usuario confirma.
Future<bool> confirmarAccion(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  String textoConfirmar = 'Confirmar',
  bool destructiva = false,
}) async {
  final esquema = Theme.of(context).colorScheme;
  final respuesta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: destructiva
              ? FilledButton.styleFrom(
                  backgroundColor: esquema.error,
                  foregroundColor: esquema.onError,
                  minimumSize: const Size(0, 44),
                )
              : FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(context, true),
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );
  return respuesta ?? false;
}

/// Celebra que el favor se completó.
/// Devuelve true si la persona quiere valorar la experiencia ahora.
Future<bool> celebrarFavorCompletado(BuildContext context) async {
  final valorar = await showDialog<bool>(
    context: context,
    builder: (context) {
      final fondo = Theme.of(context).colorScheme.surfaceContainerHigh;
      return AlertDialog(
        backgroundColor: fondo,
        icon: AnimacionLottie(Animacion.exito, tamano: 180, fondo: fondo),
        title: const Text('¡Favor completado!', textAlign: TextAlign.center),
        content: const Text(
          'Sumaste un eslabón a tu comunidad. ¿Cómo fue la experiencia?',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Más tarde'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Valorar ahora'),
          ),
        ],
      );
    },
  );
  return valorar ?? false;
}

/// Diálogo para que el voluntario escriba un mensaje opcional al ofrecerse.
/// Devuelve null si cancela.
Future<String?> pedirMensajeOferta(BuildContext context, String tituloFavor) {
  return showDialog<String>(
    context: context,
    builder: (_) => _DialogoOferta(tituloFavor: tituloFavor),
  );
}

class _DialogoOferta extends StatefulWidget {
  const _DialogoOferta({required this.tituloFavor});

  final String tituloFavor;

  @override
  State<_DialogoOferta> createState() => _DialogoOfertaState();
}

class _DialogoOfertaState extends State<_DialogoOferta> {
  final _formulario = GlobalKey<FormState>();
  final _mensaje = TextEditingController();

  @override
  void dispose() {
    _mensaje.dispose();
    super.dispose();
  }

  void _enviar() {
    if (_formulario.currentState!.validate()) {
      Navigator.pop(context, _mensaje.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ofrecer ayuda'),
      content: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Te ofrecerás para «${widget.tituloFavor}».'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _mensaje,
              maxLines: 3,
              maxLength: 200,
              validator: Validadores.mensajeOferta,
              decoration: const InputDecoration(
                labelText: 'Mensaje (opcional)',
                hintText: 'Ej. Tengo carro y estoy libre el sábado.',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _enviar,
          child: const Text('Ofrecerme'),
        ),
      ],
    );
  }
}
