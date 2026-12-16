/// Mensaje que se muestra al usuario cuando otra persona cambia algo
/// importante en uno de sus favores o cuando llega un push de Firebase.
class Aviso {
  const Aviso({
    required this.favorId,
    required this.titulo,
    required this.cuerpo,
  });

  /// Favor que se abre al tocar el aviso. Vacío si el mensaje es general.
  final String favorId;
  final String titulo;
  final String cuerpo;
}
