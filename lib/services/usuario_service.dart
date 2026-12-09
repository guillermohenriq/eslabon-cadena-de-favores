import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/usuario.dart';
import '../models/zonas.dart';
import 'servicio_excepcion.dart';

/// Lectura y escritura de perfiles en la colección `usuarios`.
class UsuarioService {
  UsuarioService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _usuarios =>
      _db.collection('usuarios');

  Future<void> crearPerfil(Usuario usuario) {
    return ejecutarRemoto(
      () => _usuarios.doc(usuario.id).set({
        ...usuario.aMapa(),
        'creadoEn': FieldValue.serverTimestamp(),
      }),
    );
  }

  /// Si la cuenta existe en Auth pero no tiene perfil (por ejemplo, si el
  /// registro se interrumpió), lo crea con los datos disponibles.
  Future<void> asegurarPerfil(User user) async {
    final doc = await ejecutarRemoto(() => _usuarios.doc(user.uid).get());
    if (doc.exists) return;
    final email = user.email ?? '';
    await crearPerfil(
      Usuario(
        id: user.uid,
        nombre: user.displayName ?? email.split('@').first,
        email: email,
        zona: zonasDisponibles.first,
      ),
    );
  }

  Stream<Usuario?> escucharUsuario(String uid) {
    return _usuarios.doc(uid).snapshots().map((doc) {
      final datos = doc.data();
      return datos == null ? null : Usuario.desdeMapa(doc.id, datos);
    });
  }

  Future<void> actualizarPerfil({
    required String uid,
    required String nombre,
    required String zona,
  }) {
    return ejecutarRemoto(
      () => _usuarios.doc(uid).update({'nombre': nombre.trim(), 'zona': zona}),
    );
  }
}
