# Encarguitos — Cadena de Favores

> *Cada favor suma un eslabón a tu comunidad.*

Proyecto final de **Programación Móvil (CCC218) — Q4**, opción **06 “Cadena de Favores”**.  
**Universidad:** CEUTEC · **Docente:** Ing. Alejandro Cruz · **Fecha:** Diciembre de 2026

## Objetivo

Conectar a personas que necesitan ayuda con voluntarios de su misma comunidad, con un
proceso ordenado y transparente: se publica la necesidad, se elige a un voluntario,
ambas personas confirman que el favor se realizó y se valoran mutuamente.

## Problema y usuarios

- **Problema:** pedir ayuda a vecinos o compañeros depende hoy de grupos de chat
  desordenados, donde las solicitudes se pierden y no hay forma de saber quién es confiable.
- **Usuarios:** vecinos de una colonia o estudiantes de un campus en Honduras que necesitan ayuda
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

- **Precio acordado desde el inicio.** Quien pide el favor indica cuánto ofrece en lempiras, o que es gratis.
- **Reputación con insignias.** Primer eslabón, Mano amiga, Pilar del barrio y Cinco estrellas.
- **Ofertas con contexto.** El solicitante elige viendo las estrellas y los favores realizados de cada voluntario.
- **Avisos en tiempo real.** Cada aviso le dice a la persona qué le toca hacer. “Mis favores” lleva un contador
  con los favores que esperan una acción suya, aunque no tuviera la sesión abierta cuando ocurrió.
- **Mensajes a la comunidad por zona.** Desde Firebase se puede avisar a todas las personas o solo a
  las de una zona, incluso con la app cerrada.

## Evidencias técnicas

| Evidencia | Implementación |
|-----------|----------------|
| Autenticación | Firebase Auth con correo y contraseña (`AuthService`) |
| Base de datos | Cloud Firestore: `usuarios`, `favores`, `favores/{id}/ofertas`, `valoraciones` |
| CRUD | Favor: crear, consultar (tiempo real), editar y eliminar (mientras está *solicitado*) |
| SharedPreferences | Tema claro/oscuro, avisos activados, filtros de zona y categoría, último correo (`PreferenciasService`) |
| Notificaciones locales | `flutter_local_notifications`: nuevo voluntario, te eligieron, falta confirmar, favor completado (`AvisosFavoresService` + `NotificacionService`) |
| Notificaciones push | `firebase_messaging` (Firebase Cloud Messaging): mensajes enviados desde la consola de Firebase, por tema o a un dispositivo (`PushService`) |
| Estados de UI | `VistaCargando`, `VistaVacia`, `VistaError` (con animaciones Lottie), `BotonCarga`, SnackBars de éxito/error |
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
├── main.dart                     # Inicializa Firebase, preferencias y notificaciones
├── firebase_options.dart         # Generado por `flutterfire configure`
├── models/                       # Favor, Usuario, Oferta, Valoracion, Reputacion, enums
├── pages/                        # Las 6 pantallas + AuthGate
├── services/                     # Firebase, SharedPreferences, avisos locales y push
├── widgets/                      # Componentes reutilizables
├── theme/app_theme.dart          # Identidad visual (terracota, salvia y crema)
└── utils/                        # Validadores y formato de fechas
test/                             # Pruebas de modelos, validadores, formulario, avisos, push y widgets
assets/branding/                  # Logo, ícono de la app y lámina de marca
assets/lottie/                    # Animaciones: carga, éxito, error y vacío
tool/generar_marca.py             # Dibuja el logo y los íconos a partir de una sola geometría
tool/generar_lotties.py           # Genera las animaciones con los eslabones del logo
firestore.rules                   # Reglas de seguridad
CUENTAS_PRUEBA.md                 # Cuentas de demostración para pruebas rápidas
Informe_Encarguitos.docx          # Informe técnico del proyecto final
Encarguitos_Presentacion.pptx     # Presentación ejecutiva del proyecto
```

## Marca e íconos

El logo son dos eslabones entrelazados en terracota y salvia sobre crema, inclinados a 45°.
Cada eslabón pasa por encima del otro en uno de los cruces, como en una cadena real.
La geometría completa está en `tool/generar_marca.py`, y `assets/branding/lamina_de_marca.png`
muestra cómo se construye.

![Lámina de marca de Encarguitos](assets/branding/lamina_de_marca.png)

- **Dentro de la app:** el widget `LogoEncarguitos` usa `logo_claro.png` u `logo_oscuro.png`
  según el tema; `IconoApp` muestra el ícono en el panel de bienvenida.
- **Ícono de la app:** Android (ícono adaptable y temático en Android 13+), iOS, web
  (favicon y "maskable"), Windows y macOS. Los genera `flutter_launcher_icons`, con la
  configuración al final de `pubspec.yaml`.

Para cambiar el logo, editar las medidas o colores en `tool/generar_marca.py` y ejecutar:

```bash
python3 tool/generar_marca.py      # requiere pycairo
dart run flutter_launcher_icons
```

## Animaciones (Lottie)

Son propias: usan los mismos eslabones del logo. El widget `AnimacionLottie` las muestra.

| Animación | Cuándo aparece |
|-----------|----------------|
| `carga` | Mientras se cargan datos (`VistaCargando`) |
| `exito` | Al quedar completado un favor; invita a valorar la experiencia |
| `error` | Cuando algo falla (`VistaError`) |
| `vacio` | Detrás del ícono de las listas sin resultados (`VistaVacia`) |

Cambian de color con el tema claro u oscuro y se quedan quietas si el teléfono tiene desactivadas las
animaciones. Para modificarlas, editar `tool/generar_lotties.py` y ejecutar:

```bash
python3 tool/generar_lotties.py    # no requiere instalar nada
```

## Precio de los favores

Quien pide ayuda escribe un precio de 0 a 10,000 lempiras; 0 se muestra como “Gratis”. Aparece en la
tarjeta y en el detalle, y en Explorar se puede ordenar por “Mejor precio”. Solo quien pidió el favor
puede cambiarlo, y únicamente antes de elegir a un voluntario: lo controlan la app y `firestore.rules`.

## Modelo de datos (Firestore)

Todo se guarda en la nube, en la base `(default)` de Cloud Firestore del proyecto `eslabon-favores-q4`.
Los favores de todas las cuentas están en la colección `favores`; `solicitanteId`, `postulantesIds` y
`voluntarioId` guardan el uid de Firebase Auth de cada persona. La app no tiene un servidor propio: usa los
paquetes oficiales de Firebase. Los endpoints REST equivalentes están en la sección 5.4 de
`Informe_Encarguitos.docx`.

```
usuarios/{uid}                      nombre, email, zona, creadoEn
favores/{favorId}                   titulo, descripcion, categoria, zona, tiempoEstimadoMin,
                                    precio, estado, solicitanteId/Nombre, voluntarioId/Nombre,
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
`cloud_firestore`, `firebase_messaging`, `shared_preferences`, `flutter_local_notifications`, `lottie`, `intl` y
`flutter_localizations`; `flutter_launcher_icons` solo en desarrollo, para generar los íconos.
No se usa un gestor de estado externo; el estado se maneja con
`setState`, `StreamBuilder` y `ValueListenableBuilder`.

## Configuración

**Requisitos previos:**

- **Android:** emulador o teléfono físico con **Google Play Services** (requerido por Firebase Auth y FCM).
- **Windows:** tener activado el **Modo de programador** para el soporte de enlaces simbólicos de los plugins de Firebase (`start ms-settings:developers`).

**Pasos:**

1. Instalar Flutter y ejecutar `flutter pub get`.
2. Iniciar sesión en Firebase: `firebase login`.
3. Vincular el proyecto de Firebase: `flutterfire configure`. Esto genera `lib/firebase_options.dart`.
4. En la consola de Firebase:
   - activar **Authentication → Correo/contraseña**;
   - crear la base de datos de **Cloud Firestore**.
5. Publicar las reglas: `firebase deploy --only firestore:rules`.
6. Ejecutar la app:
   - Android: `flutter run`
   - Web/escritorio: `flutter run -d chrome`
7. Generar el APK: `flutter build apk --release`. El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`.

> Proyecto de Firebase del equipo: `eslabon-favores-q4`. Ya tiene Auth (correo y contraseña),
> Firestore (`nam5`) y las reglas publicadas, así que para ejecutar la app basta con los pasos 1 y 6.
> Las cuentas de prueba están en [CUENTAS_PRUEBA.md](CUENTAS_PRUEBA.md).

## Instalar en un iPhone (sin Mac)

Compilar para iOS requiere Xcode, así que la app se compila en una Mac de GitHub Actions
(`.github/workflows/ios.yml`) y se instala desde Linux con [xtool](https://github.com/xtool-org/xtool).

1. Subir un cambio a la rama `ios-iphone` y esperar a que termine **Compilar iOS** en la pestaña *Actions*.
2. Descargar de esa ejecución el archivo `Encarguitos-ios` y descomprimirlo: contiene `Encarguitos.ipa`, sin firmar.
3. Conectar el iPhone por USB y aceptar *Confiar en esta computadora*.
4. Iniciar sesión con un Apple ID (sirve uno gratuito): `xtool auth login`.
5. Firmar e instalar: `xtool install Encarguitos.ipa`.
6. En el iPhone, activar el *Modo de desarrollador* y confiar en el certificado en
   *Ajustes → General → VPN y gestión de dispositivos*.

Con un Apple ID gratuito la app deja de abrir a los 7 días; para renovarla se repite el paso 5.

## Notificaciones push con Firebase

La app usa dos tipos de notificaciones, que comparten el canal de Android “Actividad de favores”
y el interruptor *Perfil → Avisos de actividad*:

| | Locales | Push (Firebase Cloud Messaging) |
|---|---|---|
| Quién las genera | La propia app, al detectar un cambio en Firestore | El equipo, desde la consola de Firebase |
| ¿Llegan con la app cerrada? | No | Sí |
| Para qué | “Te eligieron”, “Confirma el favor”… | Avisos a la comunidad, a una zona o sobre un favor |
| Código | `AvisosFavoresService`, `NotificacionService` | `PushService` |

Al iniciar sesión, el dispositivo se registra y se suscribe a dos temas: `comunidad` y el de su zona
(`zona_centro`, `zona_norte`, `zona_sur`, `zona_este`, `zona_oeste` o `zona_campus_universitario`).
Si la persona cambia de zona, cambia de tema. Al apagar los avisos o cerrar sesión deja de recibirlos.

**Enviar una notificación:**

1. Abrir la [consola de Firebase](https://console.firebase.google.com/project/eslabon-favores-q4/messaging)
   → **Messaging** → crear una campaña de **notificaciones**.
2. Escribir el título y el texto.
3. Elegir el destino:
   - **Un teléfono (prueba):** en la app, *Perfil → Código del dispositivo* copia el código. Pegarlo
     en **Enviar mensaje de prueba**.
   - **Un tema:** `comunidad` o `zona_…`. Un tema nuevo puede tardar en aparecer en la lista.
   - **Todas las personas:** segmentar por la app de Android `com.eslabon.app`.
4. Opcional: en los datos personalizados, agregar la clave `favorId` con el id de un favor. Al tocar
   la notificación se abre ese favor.

Requisitos: Android con Google Play y permiso de notificaciones. Este envío no necesita el plan de pago.

## Pruebas

```
flutter test
```

Hay 44 pruebas: modelos, precio, validaciones, el formulario, la lógica de avisos (qué notificación recibe cada
persona), los temas y mensajes push, las animaciones y varios widgets.

Las notificaciones push se probaron además en un emulador Pixel 10 Pro XL (Android, con Google Play)
con mensajes reales de Firebase: app abierta, en segundo plano y cerrada; envío a un dispositivo y a
los temas; apertura del favor al tocarlas; y que dejan de llegar al apagar los avisos o cerrar sesión.

## Limitaciones conocidas (fuera del alcance)

- **Push automáticos.** Los avisos automáticos (por ejemplo, “te eligieron”) funcionan con la app abierta
  o en segundo plano. Con la app cerrada solo llegan los mensajes enviados desde la consola de Firebase;
  para automatizarlos harían falta Cloud Functions, que requieren el plan de pago Blaze.
- **Push solo en Android.** En web se usan las notificaciones locales del navegador; en iPhone solo hay notificaciones
  locales, porque el push de Apple requiere una cuenta de desarrollador de pago.
- **Pagos.** El precio es informativo: la app no cobra ni transfiere dinero; se paga en persona.
- **Chat.** No hay chat entre las personas; se coordinan fuera de la app.
- **Cambiar de voluntario.** No se puede cambiar de voluntario después de elegirlo.

## Uso de inteligencia artificial

Se usó **Claude (Anthropic)**, a través de Claude Code, como asistente en estas tareas:

- **Depuración de código:** encontrar y corregir errores. Por ejemplo, después de cerrar sesión y entrar
  con otra cuenta se volvía a abrir el favor de una notificación anterior.
- **Paleta de colores y logo:** propuesta de los colores terracota, salvia y crema, y diseño del logo y de
  los íconos de la aplicación (`tool/generar_marca.py`).
- **Animaciones:** diseño y código de las animaciones Lottie (`tool/generar_lotties.py`).
- **Código:** estructura inicial, primera versión del código de la app, módulo de notificaciones push, precio de los favores
  y configuración para iOS.
- **Documentación:** redacción de este README y del informe.

Decisiones del equipo: el nombre *Encarguitos*, pensado para el público hondureño; el uso de Firebase
como servicio de datos; y la incorporación de notificaciones push, animaciones y un precio por favor. El equipo es responsable de revisar,
comprender y poder explicar todo el código entregado.

## Integrantes

| Integrante | GitHub | Responsabilidades |
|------------|--------|-------------------|
| Guillermo Alejandro Henriquez Nuñez | `guillermohenriq` | Arquitectura base, integración con Firebase (Auth, Firestore y reglas de seguridad), lógica de favores y valoraciones |
| Cristian Alejandro Andino Morales | `CristianAndin11` | Pruebas funcionales en emulador, módulo de notificaciones push (FCM), documentación y validación de flujos |
| Berta Maria Perdomo Paredes | `bertapp7-droid` | Interfaz de usuario, diseño adaptable, pruebas de usabilidad y presentación |
