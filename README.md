# Encarguitos — Community Favor Chain

> *Every favor adds a link to your community.*

**Encarguitos** is a cross-platform mobile app (Flutter + Firebase) that connects people who need a hand
with volunteers from their own neighborhood or campus. A person posts a need, picks a volunteer from
the people who offered to help, both sides confirm the favor was done, and they rate each other.

Final project for **Mobile Programming (CCC218)** at CEUTEC, Honduras, December 2026, built by a team of three.
The UI is in Spanish because it targets Honduran users.

<p align="center">
  <img src="docs/screenshots/login.jpg" width="180" alt="Sign in">
  <img src="docs/screenshots/explore.jpg" width="180" alt="Explore with search and filters">
  <img src="docs/screenshots/volunteers.jpg" width="180" alt="Favor detail with available volunteers">
  <img src="docs/screenshots/completed.jpg" width="180" alt="Completed favor with ratings">
</p>
<p align="center">
  <img src="docs/screenshots/profile.jpg" width="180" alt="Profile with reputation and badges">
  <img src="docs/screenshots/dark-mode.jpg" width="180" alt="Dark mode">
  <img src="docs/screenshots/tablet.jpg" width="388" alt="Tablet layout with side navigation rail">
</p>

## Highlights

- **Full favor lifecycle:** requested → accepted → in progress → completed, with a two-sided
  confirmation. Neither person can close a favor alone.
- **Real-time data with Cloud Firestore.** State changes go through **transactions**, so two volunteers
  can't both be picked and a favor can't be confirmed twice.
- **Server-side security** in [`firestore.rules`](firestore.rules): the rules check who may change each
  field in each state (for example, only the requester can change the price, and only before choosing a volunteer).
- **Reputation system:** star ratings, comments and badges (*Primer eslabón*, *Mano amiga*,
  *Pilar del barrio*, *Cinco estrellas*). Requesters see each volunteer's rating before choosing.
- **Notifications:**
  - *local:* "someone offered to help", "you were chosen", "please confirm";
  - *push (Firebase Cloud Messaging):* sent through topics per community and per zone, and delivered
    even when the app is closed.
- **Responsive UI:** bottom navigation on phones, a navigation rail on tablet and desktop, and a grid
  that goes from 1 to 4 columns. Light and dark themes.
- **Own visual identity:** the logo, app icons and Lottie animations are generated from code
  ([`tool/generar_marca.py`](tool/generar_marca.py), [`tool/generar_lotties.py`](tool/generar_lotties.py)).
- **44 automated tests** for models, validators, forms, notification logic, push topics and widgets.
- **iOS build without a Mac:** GitHub Actions compiles the app on a macOS runner, and the result is
  installed from Linux with [xtool](https://github.com/xtool-org/xtool).

## Tech stack

| Area | Technology |
|------|------------|
| Framework | Flutter 3.47, Dart 3.13, Material 3 |
| Auth | Firebase Authentication (email and password, password reset) |
| Database | Cloud Firestore (real-time streams, transactions, security rules) |
| Notifications | `firebase_messaging` (push), `flutter_local_notifications` (local) |
| Local storage | `shared_preferences` (theme, filters, notification toggle, last email) |
| UI | `lottie`, `intl`, `flutter_localizations` |
| CI | GitHub Actions: unsigned iOS `.ipa` build on macOS |

There is no external state management library: state lives in `setState`, `StreamBuilder` and
`ValueListenableBuilder`, which kept the code easy to explain during the project defense.

## Features

| # | Requirement | Where it lives |
|---|-------------|----------------|
| 1 | Ask for help with a specific need | `FormularioFavorPage` |
| 2 | Category, description, zone, estimated time and price | `Favor`, `FormularioFavorPage` |
| 3 | Other users offer to help | `DetalleFavorPage` → `FavorService.ofrecerAyuda` |
| 4 | The requester picks one volunteer | `DetalleFavorPage` → `FavorService.elegirVoluntario` |
| 5 | Status tracking | `EstadoFavor`, `LineaEstados` |
| 6 | Both people confirm completion | `FavorService.confirmarCompletado` |
| 7 | Rate and comment on the experience | `HojaValoracion` → `ValoracionService.valorar` |
| 8 | Favor history per participant | `PerfilPage` |
| 9 | Search by category, zone or status, and sort | `ExplorarPage` |

**Screens:** sign in / sign up, Explore, My favors ("I asked" / "I offered"), create or edit a favor,
favor detail, and profile.

## Architecture

```
lib/
├── main.dart            # Initializes Firebase, preferences and notifications
├── models/              # Favor, Usuario, Oferta, Valoracion, Reputacion, enums
├── pages/               # The six screens plus AuthGate
├── services/            # Firebase (auth, favors, ratings), SharedPreferences, local and push notifications
├── widgets/             # Reusable components (cards, status timeline, loading, empty and error views)
├── theme/app_theme.dart # Color palette and typography (terracotta, sage and cream)
└── utils/               # Validators and date formatting
test/                    # Unit and widget tests
tool/                    # Python scripts that generate the logo, icons and Lottie animations
firestore.rules          # Firestore security rules
docs/                    # Technical report and presentation (Spanish)
```

### Firestore data model

```
usuarios/{uid}                      nombre, email, zona, creadoEn
favores/{favorId}                   titulo, descripcion, categoria, zona, tiempoEstimadoMin, precio,
                                    estado, solicitanteId/Nombre, voluntarioId/Nombre, postulantesIds[],
                                    confirmoSolicitante, confirmoVoluntario, valoroSolicitante,
                                    valoroVoluntario, ultimoCambioPor, creadoEn, actualizadoEn, completadoEn
favores/{favorId}/ofertas/{uid}     voluntarioNombre, mensaje, favoresRealizados, promedioEstrellas, creadoEn
valoraciones/{favorId}_{autorId}    favorId, favorTitulo, autorId, autorNombre, destinatarioId,
                                    estrellas (1-5), comentario, autorFueVoluntario, creadoEn
```

Offer and rating document ids include the author's uid, so a person can't offer twice or rate the
same favor twice.

## Getting started

The Firebase configuration files are not committed. To run the app, connect it to your own Firebase project:

1. Install [Flutter](https://docs.flutter.dev/get-started/install) and run `flutter pub get`.
2. Create a Firebase project, then enable **Authentication → Email/Password** and **Cloud Firestore**.
3. Generate the config files (`lib/firebase_options.dart` and `android/app/google-services.json`):
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
4. Deploy the security rules: `firebase deploy --only firestore:rules`.
5. Run the app: `flutter run` (Android needs Google Play Services), or `flutter run -d chrome`.
6. Run the tests: `flutter test`.

### Sending a push notification

After sign-in, each device subscribes to the `comunidad` topic and to the topic for its zone
(`zona_centro`, `zona_norte`, and so on). From **Firebase console → Messaging**, send a notification to a
topic or to a single device. The device token is in *Perfil → Código del dispositivo*. Add a custom
data key `favorId` to open that favor when the notification is tapped.

### iPhone build (no Mac needed)

[`.github/workflows/ios.yml`](.github/workflows/ios.yml) builds an unsigned `.ipa` on a GitHub macOS
runner. It needs a repository secret named `FIREBASE_OPTIONS_DART` that holds `lib/firebase_options.dart` encoded
in base64. Download the artifact, then sign and install it from Linux with `xtool install Encarguitos.ipa`
(a free Apple ID works, but the app expires after 7 days).

## Known limitations

- Automatic push notifications with the app closed would need Cloud Functions, which require Firebase's
  paid plan. Automatic notifications work while the app is open or in the background; with the app
  closed, only notifications sent from the console arrive.
- iOS has only local notifications, because Apple push requires a paid developer account.
- The price is informational: payment happens in person.
- There is no in-app chat, and the chosen volunteer can't be changed.

## Team

| Member | GitHub | Main responsibilities |
|--------|--------|-----------------------|
| Guillermo Alejandro Henriquez Nuñez | [@guillermohenriq](https://github.com/guillermohenriq) | Base architecture, Firebase integration (Auth, Firestore, security rules), favor and rating logic |
| Cristian Alejandro Andino Morales | [@CristianAndin11](https://github.com/CristianAndin11) | Functional testing on emulator, push notifications (FCM), documentation and flow validation |
| Berta Maria Perdomo Paredes | [@bertapp7-droid](https://github.com/bertapp7-droid) | User interface, responsive design, usability testing and presentation |

## Use of AI

As the course required, AI use is declared here. The team used **Claude (Anthropic)** through Claude
Code to help with debugging, the initial project structure and first version of the code, the push
notification module, the favor pricing, the iOS setup, the color palette, the logo and animations, and
the documentation. The team chose the product name, the Firebase backend and the extra features (push
notifications, animations, pricing). The team reviewed all the code and can explain every part of it, and
explained it in the final defense.
