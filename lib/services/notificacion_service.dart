import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/aviso.dart';

/// Notificaciones locales (Android, iOS, macOS y navegador web).
///
/// En Linux o Windows no se muestran: la pantalla de inicio usa
/// un SnackBar como respaldo cuando [mostrar] devuelve false.
class NotificacionService {
  NotificacionService._();

  static final NotificacionService instancia = NotificacionService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Canal de Android. Los push de Firebase usan el mismo: su id también
  /// está en AndroidManifest.xml.
  static const _canal = AndroidNotificationChannel(
    'actividad_favores',
    'Actividad de favores',
    description: 'Avisos sobre voluntarios, cambios de estado y valoraciones.',
    importance: Importance.high,
  );

  bool _inicializado = false;
  bool _permitido = false;
  int _siguienteId = 0;

  /// Emite el id del favor cuando el usuario toca una notificación.
  final StreamController<String> _toques = StreamController.broadcast();
  Stream<String> get favoresTocados => _toques.stream;

  bool get _plataformaSoportada {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  bool get permisoConcedido => _inicializado && _permitido;

  Future<void> inicializar() async {
    if (!_plataformaSoportada) return;
    try {
      // En iOS/macOS el permiso se pide después, no al iniciar.
      const darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: darwin,
          macOS: darwin,
          web: WebInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (respuesta) {
          final favorId = respuesta.payload;
          if (favorId != null && favorId.isNotEmpty) _toques.add(favorId);
        },
      );
      if (!kIsWeb) {
        // Se crea desde el inicio para que exista cuando llegue un push.
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.createNotificationChannel(_canal);
      }
      _inicializado = true;
      if (kIsWeb) {
        _permitido =
            _web?.permissionStatus == WebNotificationPermission.granted;
      }
    } catch (e) {
      debugPrint('No se pudieron iniciar las notificaciones: $e');
    }
  }

  /// Pide permiso al sistema. En web debe llamarse después de que el
  /// usuario toque un botón; si no, el navegador bloquea la solicitud.
  Future<bool> solicitarPermiso() async {
    if (!_inicializado) return false;
    try {
      bool? concedido;
      if (kIsWeb) {
        concedido = await _web?.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        concedido = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        // En Android 12 o menor no hace falta pedir permiso (devuelve null).
        concedido ??= true;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        concedido = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      } else if (defaultTargetPlatform == TargetPlatform.macOS) {
        concedido = await _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }
      _permitido = concedido ?? false;
    } catch (e) {
      debugPrint('No se pudo pedir permiso de notificaciones: $e');
      _permitido = false;
    }
    return _permitido;
  }

  /// Muestra el aviso como notificación del sistema.
  /// Devuelve false si no fue posible (sin permiso o plataforma sin soporte).
  Future<bool> mostrar(Aviso aviso) async {
    if (!permisoConcedido) return false;
    try {
      await _plugin.show(
        id: _siguienteId++,
        title: aviso.titulo,
        body: aviso.cuerpo,
        payload: aviso.favorId,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _canal.id,
            _canal.name,
            channelDescription: _canal.description,
            importance: _canal.importance,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
          macOS: const DarwinNotificationDetails(),
        ),
      );
      return true;
    } catch (e) {
      debugPrint('No se pudo mostrar la notificación: $e');
      return false;
    }
  }

  WebFlutterLocalNotificationsPlugin? get _web => _plugin
      .resolvePlatformSpecificImplementation<
        WebFlutterLocalNotificationsPlugin
      >();
}
