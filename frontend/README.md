# Prism app

The Flutter client of [Prism](../README.md). It runs on Android, iOS and the web from one codebase and talks only to the [Prism API](../backend/README.md). Movie data comes from TMDB through that API; posters and photos load from TMDB's image CDN.

| | |
|---|---|
| SDK | Flutter 3.44, Dart 3.12 |
| State | `provider` with one `AppState` (`ChangeNotifier`) |
| Networking | `http` with a Bearer token, timeouts and a single `ApiException` type |
| Session | Token saved with `shared_preferences`; the app restores it on launch |
| Tickets | `qr_flutter` draws the QR, `mobile_scanner` reads it for staff |
| Look | Inter (`google_fonts`), frosted-glass floating controls with `BackdropFilter`, neutral palette with one lavender accent |
| Locale | Spanish (es-MX) dates and currency with `intl` and `flutter_localizations` |
| Quality | `flutter analyze` with stricter lints, `dart format` (120 columns), `flutter test`, all in CI |

## Layout

```
lib/
├── main.dart                 App entry: theme, locale, providers, session restore
├── core/
│   ├── api.dart              HTTP client and ApiException
│   ├── config.dart           API_URL from --dart-define
│   ├── format.dart           Money, dates, runtimes and countdowns in es-MX
│   └── theme.dart            Design tokens (colors, type scale, radii) and ThemeData
├── models/models.dart        Typed models parsed from the API (Movie, CastMember, Showtime, Reservation…)
├── state/app_state.dart      Session, cached catalog and every API call the screens use
├── widgets/prism.dart        Shared UI: glass tab bar, buttons, poster art, skeletons, empty and error states, Loader
└── screens/
    ├── welcome_screen.dart, auth_screens.dart
    ├── shell.dart            Floating tab bar: Home, Search, Tickets, Favorites, Profile
    ├── home_screen.dart, search_screen.dart, catalog_screens.dart (coming soon, events, cinemas)
    ├── movie_detail_screen.dart, reviews_screen.dart
    ├── booking_screens.dart  Showtimes, seat map, confirmation
    ├── ticket_pass_screen.dart, tickets_screen.dart
    ├── favorites_screen.dart, notifications_screen.dart, profile_screen.dart
    └── admin/                Dashboard, CRUD forms, TMDB import and sync, ticket validation
```

Screens never call `http` directly. They ask `AppState`, which calls the API and turns every failure into an `ApiException` with a Spanish message. `Loader` shows a skeleton while loading, an error state with a retry button if the call fails, and an empty state when there's nothing to show.

## Running

Start the API first (see [backend/README.md](../backend/README.md)), then:

```bash
flutter pub get
flutter run -d chrome                                          # web, API on localhost:3333
flutter run --dart-define=API_URL=http://10.0.2.2:3333         # Android emulator
flutter run --dart-define=API_URL=http://192.168.1.50:3333     # physical device on your network
```

Builds:

```bash
flutter build web --release --dart-define=API_URL=https://your-api.example.com
flutter build apk --release --dart-define=API_URL=https://your-api.example.com
```

## Checks

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```

## Design

The visual language follows [`docs/design`](../docs/design): a light neutral background, large type, and glass only on floating controls (tab bar, navigation bar, sheets). The movie detail and the ticket switch to dark over the poster. Every glass effect is a `BackdropFilter` blur, so it works on all three platforms.

---

This product uses the TMDB API but is not endorsed or certified by TMDB.
