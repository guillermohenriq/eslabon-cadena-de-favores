import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../models/aviso.dart';
import 'preferencias_service.dart';

/// Notificaciones push con Firebase Cloud Messaging (FCM).
///
/// Se envían desde la consola de Firebase y llegan aunque la app esté
/// cerrada. Cada dispositivo se suscribe a dos temas:
///  - `comunidad`: mensajes para todas las personas;
///  - `zona_<zona>`: mensajes solo para una zona (ej. `zona_centro`).
///
/// Si el mensaje trae el dato `favorId`, al tocarlo se abre ese favor.
/// Solo funciona en Android, la plataforma móvil configurada en Firebase.
class PushService {
  PushService._();

  static final PushService instancia = PushService._();

  static const temaComunidad = 'comunidad';

  final PreferenciasService _prefs = PreferenciasService.instancia;

  /// Se usa un getter para no tocar Firebase antes de inicializarlo.
  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  bool _inicializado = false;
  bool _favorInicialLeido = false;

  /// Identificador de este dispositivo en Firebase (FID). Sirve para enviar
  /// un mensaje de prueba a un solo teléfono. Es null mientras no se registra.
  final ValueNotifier<String?> idDispositivo = ValueNotifier(null);

  /// Mensajes que llegan con la app abierta. Android no los muestra
  /// solo: la pantalla de inicio los convierte en notificación local.
  Stream<Aviso> get recibidosConAppAbierta => _inicializado
      ? FirebaseMessaging.onMessage.map(avisoDesde)
      : const Stream.empty();

  /// Id del favor cuando se toca un push con la app en segundo plano.
  Stream<String> get favoresTocados => _inicializado
      ? FirebaseMessaging.onMessageOpenedApp
            .map((m) => avisoDesde(m).favorId)
            .where((id) => id.isNotEmpty)
      : const Stream.empty();

  /// Se llama una vez en `main()`, después de iniciar Firebase.
  void inicializar() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _fcm.onRegistered.listen((id) => idDispositivo.value = id);
    _fcm.onUnregistered.listen((_) => idDispositivo.value = null);
    _inicializado = true;
  }

  /// Si la app estaba cerrada y se abrió tocando un push, devuelve el id
  /// del favor que hay que mostrar. Solo se lee una vez: si alguien cierra
  /// sesión y entra con otra cuenta, no se debe abrir el mismo favor.
  Future<String?> favorInicial() async {
    if (!_inicializado || _favorInicialLeido) return null;
    _favorInicialLeido = true;
    final mensaje = await _fcm.getInitialMessage();
    if (mensaje == null) return null;
    final favorId = avisoDesde(mensaje).favorId;
    return favorId.isEmpty ? null : favorId;
  }

  /// Registra el dispositivo y lo suscribe a la comunidad y a su zona.
  /// También se llama cuando la persona cambia de zona en su perfil.
  Future<void> activar(String zona) async {
    if (!_inicializado) return;
    try {
      await _fcm.setAutoInitEnabled(true);
      await _fcm.register();
      await _fcm.subscribeToTopic(temaComunidad);

      final nuevo = temaDeZona(zona);
      final anterior = _prefs.temaZona;
      if (anterior != null && anterior != nuevo) {
        await _fcm.unsubscribeFromTopic(anterior);
      }
      await _fcm.subscribeToTopic(nuevo);
      await _prefs.guardarTemaZona(nuevo);
    } catch (e) {
      // Sin internet o sin Google Play: la app funciona igual sin push.
      debugPrint('No se pudieron activar las notificaciones push: $e');
    }
  }

  /// Deja de recibir push (al apagar los avisos o cerrar sesión).
  Future<void> desactivar() async {
    if (!_inicializado) return;
    try {
      await _fcm.unsubscribeFromTopic(temaComunidad);
      final zona = _prefs.temaZona;
      if (zona != null) await _fcm.unsubscribeFromTopic(zona);
      await _prefs.guardarTemaZona(null);
      // Sin esto, Firebase volvería a registrar el dispositivo al abrir la app.
      await _fcm.setAutoInitEnabled(false);
      await _fcm.unregister();
    } catch (e) {
      debugPrint('No se pudieron desactivar las notificaciones push: $e');
    }
  }

  // ---------- Funciones puras (se prueban sin Firebase) ----------

  /// "Campus universitario" -> "zona_campus_universitario".
  /// FCM no acepta espacios ni tildes en el nombre de un tema.
  static String temaDeZona(String zona) {
    const reemplazos = {
      'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n', //
    };
    var texto = zona.trim().toLowerCase();
    reemplazos.forEach((con, sin) => texto = texto.replaceAll(con, sin));
    return 'zona_${texto.replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
  }

  /// Convierte el mensaje de Firebase en el [Aviso] que usa la app.
  static Aviso avisoDesde(RemoteMessage mensaje) {
    return Aviso(
      favorId: mensaje.data['favorId'] as String? ?? '',
      titulo: mensaje.notification?.title ?? 'Encarguitos',
      cuerpo: mensaje.notification?.body ?? '',
    );
  }
}
