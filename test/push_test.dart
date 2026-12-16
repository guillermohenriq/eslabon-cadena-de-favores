import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/models/zonas.dart';
import 'package:proyecto_final/services/push_service.dart';

void main() {
  group('temaDeZona', () {
    test('quita espacios, tildes y mayúsculas', () {
      expect(PushService.temaDeZona('Centro'), 'zona_centro');
      expect(
        PushService.temaDeZona('Campus universitario'),
        'zona_campus_universitario',
      );
      expect(PushService.temaDeZona('El Peñón Bajío'), 'zona_el_penon_bajio');
    });

    test('todas las zonas dan un tema válido y distinto', () {
      final temas = zonasDisponibles.map(PushService.temaDeZona).toSet();
      expect(temas.length, zonasDisponibles.length);
      expect(temas, everyElement(matches(r'^[a-zA-Z0-9-_.~%]+$')));
    });
  });

  group('avisoDesde', () {
    test('usa el favorId del mensaje para saber qué abrir', () {
      final aviso = PushService.avisoDesde(
        const RemoteMessage(
          notification: RemoteNotification(title: 'Hola', body: 'Mundo'),
          data: {'favorId': 'f1'},
        ),
      );
      expect(aviso.titulo, 'Hola');
      expect(aviso.cuerpo, 'Mundo');
      expect(aviso.favorId, 'f1');
    });

    test('un mensaje general no abre ningún favor', () {
      final aviso = PushService.avisoDesde(
        const RemoteMessage(notification: RemoteNotification(title: 'Hola')),
      );
      expect(aviso.favorId, isEmpty);
    });
  });
}
