/// Reglas de validación de los formularios.
/// Cada función devuelve null si el valor es válido o el mensaje de error.
class Validadores {
  Validadores._();

  static final RegExp _formatoEmail = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static String? nombre(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Escribe tu nombre.';
    if (texto.length < 3) return 'El nombre debe tener al menos 3 letras.';
    if (texto.length > 40) return 'Máximo 40 caracteres.';
    if (RegExp(r'\d').hasMatch(texto)) {
      return 'El nombre no debe tener números.';
    }
    return null;
  }

  static String? email(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Escribe tu correo.';
    if (!_formatoEmail.hasMatch(texto)) {
      return 'Correo no válido (ej. ana@correo.com).';
    }
    return null;
  }

  static String? contrasena(String? valor) {
    final texto = valor ?? '';
    if (texto.isEmpty) return 'Escribe tu contraseña.';
    if (texto.length < 6) return 'Debe tener al menos 6 caracteres.';
    return null;
  }

  static String? Function(String?) confirmarContrasena(String original) {
    return (valor) {
      if ((valor ?? '').isEmpty) return 'Repite tu contraseña.';
      if (valor != original) return 'Las contraseñas no coinciden.';
      return null;
    };
  }

  static String? titulo(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Escribe un título.';
    if (texto.length < 5) return 'Usa al menos 5 caracteres.';
    if (texto.length > 60) return 'Máximo 60 caracteres.';
    return null;
  }

  static String? descripcion(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Describe qué necesitas.';
    if (texto.length < 15) {
      return 'Agrega más detalles (mínimo 15 caracteres).';
    }
    if (texto.length > 500) return 'Máximo 500 caracteres.';
    return null;
  }

  /// Tiempo estimado en minutos: entre 5 minutos y 8 horas.
  static String? tiempoEstimado(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Indica el tiempo estimado.';
    final minutos = int.tryParse(texto);
    if (minutos == null) return 'Escribe solo números.';
    if (minutos < 5) return 'Mínimo 5 minutos.';
    if (minutos > 480) return 'Máximo 480 minutos (8 horas).';
    return null;
  }

  /// Precio en lempiras: de 0 (gratis) a 10,000.
  static String? precio(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Escribe un precio, o 0 si es gratis.';
    final lempiras = int.tryParse(texto);
    if (lempiras == null || lempiras < 0) return 'Escribe solo números.';
    if (lempiras > 10000) return 'Máximo L 10,000.';
    return null;
  }

  static String? comentario(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Cuéntanos cómo te fue.';
    if (texto.length < 5) return 'Escribe al menos 5 caracteres.';
    if (texto.length > 300) return 'Máximo 300 caracteres.';
    return null;
  }

  /// El mensaje al ofrecerse es opcional, pero con un límite.
  static String? mensajeOferta(String? valor) {
    if ((valor?.trim().length ?? 0) > 200) return 'Máximo 200 caracteres.';
    return null;
  }
}
