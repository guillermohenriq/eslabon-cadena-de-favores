import 'package:firebase_auth/firebase_auth.dart';

import '../models/usuario.dart';
import 'servicio_excepcion.dart';
import 'usuario_service.dart';

/// Registro, inicio y cierre de sesión con Firebase Authentication.
class AuthService {
  AuthService({FirebaseAuth? auth, UsuarioService? usuarioService})
    : _auth = auth ?? FirebaseAuth.instance,
      _usuarioService = usuarioService ?? UsuarioService();

  final FirebaseAuth _auth;
  final UsuarioService _usuarioService;

  /// Emite un valor cada vez que alguien inicia o cierra sesión.
  Stream<User?> get cambiosDeSesion => _auth.authStateChanges();

  User? get usuarioActual => _auth.currentUser;

  Future<void> iniciarSesion({
    required String email,
    required String contrasena,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: contrasena,
      );
    } on FirebaseAuthException catch (e) {
      throw ServicioExcepcion(_mensajeDeError(e));
    } catch (e) {
      throw ServicioExcepcion.desde(e);
    }
  }

  /// Crea la cuenta en Auth y su perfil público en Firestore.
  Future<void> registrar({
    required String nombre,
    required String email,
    required String contrasena,
    required String zona,
  }) async {
    try {
      final credencial = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: contrasena,
      );
      final user = credencial.user!;
      await user.updateDisplayName(nombre.trim());
      await _usuarioService.crearPerfil(
        Usuario(
          id: user.uid,
          nombre: nombre.trim(),
          email: email.trim(),
          zona: zona,
        ),
      );
    } on FirebaseAuthException catch (e) {
      throw ServicioExcepcion(_mensajeDeError(e));
    } catch (e) {
      throw ServicioExcepcion.desde(e);
    }
  }

  Future<void> recuperarContrasena(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw ServicioExcepcion(_mensajeDeError(e));
    } catch (e) {
      throw ServicioExcepcion.desde(e);
    }
  }

  Future<void> cerrarSesion() => _auth.signOut();

  /// Traduce los códigos de Firebase Auth a mensajes en español.
  String _mensajeDeError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'El correo no tiene un formato válido.';
      case 'user-disabled':
        return 'Esta cuenta fue deshabilitada.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos.';
      case 'email-already-in-use':
        return 'Ya existe una cuenta con este correo. Inicia sesión.';
      case 'weak-password':
        return 'La contraseña es muy débil. Usa al menos 6 caracteres.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.';
      case 'network-request-failed':
        return 'Sin conexión a internet. Revisa tu red.';
      case 'operation-not-allowed':
        return 'El inicio de sesión con correo no está habilitado en Firebase.';
      default:
        return 'No se pudo completar la operación (${e.code}).';
    }
  }
}
