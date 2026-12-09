import 'package:flutter/material.dart';

/// Campo de formulario con el estilo de la app.
/// Valida mientras el usuario escribe (después del primer cambio).
class CampoTexto extends StatelessWidget {
  const CampoTexto({
    super.key,
    required this.controlador,
    required this.etiqueta,
    this.icono,
    this.pista,
    this.validador,
    this.teclado,
    this.accionTeclado,
    this.lineas = 1,
    this.maxCaracteres,
    this.autocompletado,
    this.alEnviar,
    this.habilitado = true,
  });

  final TextEditingController controlador;
  final String etiqueta;
  final IconData? icono;
  final String? pista;
  final FormFieldValidator<String>? validador;
  final TextInputType? teclado;
  final TextInputAction? accionTeclado;
  final int lineas;
  final int? maxCaracteres;
  final Iterable<String>? autocompletado;
  final ValueChanged<String>? alEnviar;
  final bool habilitado;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controlador,
      validator: validador,
      keyboardType: teclado,
      textInputAction: accionTeclado,
      minLines: lineas > 1 ? 3 : 1,
      maxLines: lineas,
      maxLength: maxCaracteres,
      autofillHints: autocompletado,
      onFieldSubmitted: alEnviar,
      enabled: habilitado,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: etiqueta,
        hintText: pista,
        prefixIcon: icono == null ? null : Icon(icono),
        alignLabelWithHint: lineas > 1,
      ),
    );
  }
}

/// Campo de contraseña con botón para mostrar u ocultar el texto.
class CampoContrasena extends StatefulWidget {
  const CampoContrasena({
    super.key,
    required this.controlador,
    this.etiqueta = 'Contraseña',
    this.validador,
    this.accionTeclado,
    this.alEnviar,
    this.esNueva = false,
  });

  final TextEditingController controlador;
  final String etiqueta;
  final FormFieldValidator<String>? validador;
  final TextInputAction? accionTeclado;
  final ValueChanged<String>? alEnviar;

  /// true en el registro (ayuda a los gestores de contraseñas).
  final bool esNueva;

  @override
  State<CampoContrasena> createState() => _CampoContrasenaState();
}

class _CampoContrasenaState extends State<CampoContrasena> {
  bool _oculta = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controlador,
      validator: widget.validador,
      obscureText: _oculta,
      textInputAction: widget.accionTeclado,
      onFieldSubmitted: widget.alEnviar,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      autofillHints: [
        widget.esNueva ? AutofillHints.newPassword : AutofillHints.password,
      ],
      decoration: InputDecoration(
        labelText: widget.etiqueta,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: _oculta ? 'Mostrar contraseña' : 'Ocultar contraseña',
          onPressed: () => setState(() => _oculta = !_oculta),
          icon: Icon(
            _oculta ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }
}
