# Eslabón — Cadena de Favores

> *Cada favor suma un eslabón a tu comunidad.*

Proyecto final de **Programación Móvil (CCC218) — Q4**, opción **06 “Cadena de Favores”**.

## Objetivo

Conectar a personas que necesitan ayuda con voluntarios de su misma comunidad, con un
proceso ordenado y transparente: se publica la necesidad, se elige a un voluntario,
ambas personas confirman que el favor se realizó y se valoran mutuamente.

## Problema y usuarios

- **Problema:** pedir ayuda a vecinos o compañeros depende hoy de grupos de chat
  desordenados, donde las solicitudes se pierden y no hay forma de saber quién es confiable.
- **Usuarios:** vecinos de una colonia o estudiantes de un campus que necesitan ayuda
  puntual (mandados, tutorías, mascotas, reparaciones…) o que quieren ofrecer su tiempo.

## Funciones (requisitos del docente)

| # | Requisito | Dónde se cumple |
|---|-----------|-----------------|
| 1 | Solicitar ayuda para una necesidad concreta | `FormularioFavorPage` |
| 2 | Categoría, descripción, zona y tiempo estimado | `Favor`, `FormularioFavorPage` |
| 3 | Otros usuarios se ofrecen para el favor | `DetalleFavorPage` → `FavorService.ofrecerAyuda` |
| 4 | El solicitante elige a una persona | `DetalleFavorPage` → `FavorService.elegirVoluntario` |
| 5 | Estados: solicitado, aceptado, en proceso, completado | `EstadoFavor`, `LineaEstados` |
| 6 | Ambas personas confirman que se completó | `FavorService.confirmarCompletado` |
| 7 | Valorar la experiencia y comentar | `HojaValoracion` → `ValoracionService.valorar` |
| 8 | Favores realizados por cada participante | `PerfilPage` |
| 9 | Buscar por categoría, zona o estado | `ExplorarPage` (búsqueda, filtros y orden) |

**Elemento diferenciador:**

- **Reputación con insignias.** Primer eslabón, Mano amiga, Pilar del barrio y Cinco estrellas.
- **Ofertas con contexto.** El solicitante elige viendo las estrellas y los favores realizados de cada voluntario.
- **Avisos en tiempo real.** Cada aviso le dice a la persona qué le toca hacer.

## Evidencias técnicas

| Evidencia | Implementación |
|-----------|----------------|
| Autenticación | Firebase Auth con correo y contraseña (`AuthService`) |
| Base de datos | Cloud Firestore: `usuarios`, `favores`, `favores/{id}/ofertas`, `valoraciones` |
| CRUD | Favor: crear, consultar (tiempo real), editar y eliminar (mientras está *solicitado*) |
| SharedPreferences | Tema claro/oscuro, avisos activados, filtros de zona y categoría, último correo (`PreferenciasService`) |
| Notificaciones locales | `flutter_local_notifications`: nuevo voluntario, te eligieron, falta confirmar, favor completado (`AvisosFavoresService` + `NotificacionService`) |
| Estados de UI | `VistaCargando`, `VistaVacia`, `VistaError`, `BotonCarga`, SnackBars de éxito/error |
| Validaciones | `Validadores` + formularios con `autovalidateMode` |
| Concurrencia | Transacciones de Firestore para ofrecerse, elegir, confirmar y valorar |
| Diseño adaptable | Barra inferior en teléfono, riel lateral en tablet/escritorio, cuadrícula de 1 a 4 columnas |
| Seguridad | `firestore.rules` valida quién puede cambiar qué en cada estado |

## Pantallas (6)

1. **Acceso:** iniciar sesión, registrarse y recuperar la contraseña.
2. **Explorar:** lista con búsqueda, filtros y orden.
3. **Mis favores:** pestañas “Pedí ayuda” y “Me ofrecí”, con la siguiente acción pendiente.
4. **Formulario:** crear o editar un favor.
5. **Detalle:** información, línea de estados, voluntarios, acciones y valoraciones.
6. **Perfil:** reputación, insignias, historial, valoraciones y ajustes.

## Estructura

```
lib/
├── main.dart                 # Inicializa Firebase, preferencias y notificaciones
├── firebase_options.dart     # Generado por `flutterfire configure`
├── models/                   # Favor, Usuario, Oferta, Valoracion, Reputacion, enums
├── pages/                    # Las 6 pantallas + AuthGate
├── services/                 # Firebase, SharedPreferences y notificaciones
├── widgets/                  # Componentes reutilizables
├── theme/app_theme.dart      # Identidad visual (terracota, salvia y crema)
└── utils/                    # Validadores y formato de fechas
test/                         # Pruebas de modelos, validadores, avisos y widgets
assets/branding/              # Logo, ícono de la app y lámina de marca
tool/generar_marca.py         # Dibuja el logo y los íconos a partir de una sola geometría
firestore.rules               # Reglas de seguridad
```

## Marca e íconos

El logo son dos eslabones entrelazados en terracota y salvia sobre crema, inclinados a 45°.
Cada eslabón pasa por encima del otro en uno de los cruces, como en una cadena real.
La geometría completa está en `tool/generar_marca.py`, y `assets/branding/lamina_de_marca.png`
muestra cómo se construye.

- **Dentro de la app:** el widget `LogoEslabon` usa `logo_claro.png` u `logo_oscuro.png`
  según el tema; `IconoApp` muestra el ícono en el panel de bienvenida.
- **Ícono de la app:** Android (ícono adaptable y temático en Android 13+), iOS, web
  (favicon y "maskable"), Windows y macOS. Los genera `flutter_launcher_icons`, con la
  configuración al final de `pubspec.yaml`.

Para cambiar el logo, editar las medidas o colores en `tool/generar_marca.py` y ejecutar:

```bash
python3 tool/generar_marca.py      # requiere pycairo
dart run flutter_launcher_icons
```

## Modelo de datos (Firestore)

```
usuarios/{uid}                      nombre, email, zona, creadoEn
favores/{favorId}                   titulo, descripcion, categoria, zona, tiempoEstimadoMin,
                                    estado, solicitanteId/Nombre, voluntarioId/Nombre,
                                    postulantesIds[], confirmoSolicitante, confirmoVoluntario,
                                    valoroSolicitante, valoroVoluntario, ultimoCambioPor,
                                    creadoEn, actualizadoEn, completadoEn
favores/{favorId}/ofertas/{uid}     voluntarioNombre, mensaje, favoresRealizados,
                                    promedioEstrellas, creadoEn
valoraciones/{favorId}_{autorId}    favorId, favorTitulo, autorId, autorNombre,
                                    destinatarioId, estrellas (1-5), comentario,
                                    autorFueVoluntario, creadoEn
```

## Tecnologías

Flutter 3.47 y Dart 3.13, con estos paquetes: `firebase_core`, `firebase_auth`,
`cloud_firestore`, `shared_preferences`, `flutter_local_notifications`, `intl` y
`flutter_localizations`; `flutter_launcher_icons` solo en desarrollo, para generar los íconos.
No se usa un gestor de estado externo; el estado se maneja con
`setState`, `StreamBuilder` y `ValueListenableBuilder`.

## Configuración

1. Instalar Flutter y ejecutar `flutter pub get`.
2. Iniciar sesión en Firebase: `firebase login`.
3. Vincular el proyecto de Firebase: `flutterfire configure`. Esto genera `lib/firebase_options.dart`.
4. En la consola de Firebase:
   - activar **Authentication → Correo/contraseña**;
   - crear la base de datos de **Cloud Firestore**.
5. Publicar las reglas: `firebase deploy --only firestore:rules`.

> Proyecto de Firebase del equipo: `eslabon-favores-q4`. Ya tiene Auth (correo y contraseña),
> Firestore (`nam5`) y las reglas publicadas. Las cuentas de prueba están en `CUENTAS_PRUEBA.md`.
6. Ejecutar la app:
   - Android: `flutter run`
   - Web/escritorio: `flutter run -d chrome`
7. Generar el APK: `flutter build apk --release`. El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`.

## Pruebas

```
flutter test
```

Hay 28 pruebas: modelos, validaciones, la lógica de avisos (qué notificación recibe cada
persona) y varios widgets.

## Limitaciones conocidas (fuera del alcance)

- **Avisos con la app cerrada.** Los avisos funcionan con la app abierta o en segundo plano.
  Para recibirlos con la app cerrada harían falta Cloud Functions y FCM, que requieren el plan de pago Blaze.
- **Chat.** No hay chat entre las personas; se coordinan fuera de la app.
- **Cambiar de voluntario.** No se puede cambiar de voluntario después de elegirlo.

## Uso de inteligencia artificial

*(Completar por el equipo antes de la entrega.)* Se usó Claude (Anthropic) como asistente para
proponer la estructura inicial del proyecto y escribir una primera versión del código, que el
equipo revisó y adaptó. Indicar aquí qué decisiones tomó el equipo, qué partes modificaron y
qué aprendieron de cada servicio.

## Integrantes

- *Nombre 1*: responsabilidades
- *Nombre 2*: responsabilidades
- *Nombre 3*: responsabilidades
