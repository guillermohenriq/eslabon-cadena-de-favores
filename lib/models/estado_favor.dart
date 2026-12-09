/// Ciclo de vida de un favor:
/// solicitado -> aceptado -> enProceso -> completado
enum EstadoFavor {
  /// Publicado y esperando voluntarios.
  solicitado('Solicitado'),

  /// El solicitante eligió a un voluntario.
  aceptado('Aceptado'),

  /// El favor ya se está realizando.
  enProceso('En proceso'),

  /// Ambas personas confirmaron que terminó.
  completado('Completado');

  const EstadoFavor(this.etiqueta);

  final String etiqueta;

  static EstadoFavor desdeNombre(String? nombre) {
    return EstadoFavor.values.firstWhere(
      (e) => e.name == nombre,
      orElse: () => EstadoFavor.solicitado,
    );
  }

  /// Solo se aceptan voluntarios mientras nadie ha sido elegido.
  bool get aceptaVoluntarios => this == EstadoFavor.solicitado;

  /// El solicitante solo puede editar o eliminar antes de elegir voluntario.
  bool get esEditable => this == EstadoFavor.solicitado;
}
