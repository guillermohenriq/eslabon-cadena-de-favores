/// Mensaje que se muestra al usuario cuando otra persona
/// cambia algo importante en uno de sus favores.
class Aviso {
  const Aviso({
    required this.favorId,
    required this.titulo,
    required this.cuerpo,
  });

  final String favorId;
  final String titulo;
  final String cuerpo;
}
