# Cumplimiento de requisitos

| # | Requisito | Dónde está |
|---|---|---|
| 1 | Identidad original | Nombre **Prism**, logo squircle con play facetado, paleta neutra con acento lavanda y tipografía Inter (`docs/design/2026-12-02-diseno-figma.md`, `frontend/lib/core/theme.dart`). No usa marcas de terceros |
| 2 | Flutter ↔ AdonisJS | `frontend/lib/core/api.dart` consume la API REST con token Bearer. URL configurable con `--dart-define=API_URL` |
| 3 | REST con middleware, validadores, controladores y consultas | `backend/start/routes.ts`, `app/middleware/*`, `app/validators/*`, `app/controllers/**`, servicios con transacciones y consultas Lucid |
| 4 | Cartelera actual | `GET /movies/now-showing`, pantalla Inicio. Los datos vienen de TMDB (`/movie/now_playing`, región MX) con `node ace tmdb:sync` |
| 5 | Próximos estrenos con tráiler y cuenta regresiva | `GET /movies/upcoming` (`daysUntilRelease`, `trailerUrl` de YouTube vía TMDB), `UpcomingScreen` con `Countdown` en vivo |
| 6 | Eventos | `GET /events` con filtro por tipo, `EventsScreen`, CRUD en admin |
| 7 | Registro, login y logout | `/auth/register`, `/auth/login`, `/auth/logout` (revoca el token); sesión persistente en la app |
| 8 | Perfil y preferencias | `GET/PUT /users/me`: nombre, cine preferido, avisos y géneros favoritos |
| 9 | Búsqueda por título, año y género | `GET /movies/search?q=&year=&genre=`, `SearchScreen` con filtros |
| 10 | Favoritos | `/favorites` (alta idempotente y baja), `FavoritesScreen` con estado vacío |
| 11 | Reseñas y calificaciones | `/reviews` (1–5 estrellas, una por persona) y recálculo del promedio en `movies.rating_avg` |
| 12 | Filtro por género | Chips en Inicio y Buscar, parámetro `genre` (slug o id) |
| 13 | Cines y ubicaciones simuladas | `GET /cinemas` con latitud y longitud, `CinemasScreen` con mapa y distancias simuladas |
| 14 | Horarios por fecha | `GET /showtimes?movieId&date`, `ShowtimesScreen` con selector de 7 días |
| 15 | Selección de asientos y reserva sin doble venta | `GET /showtimes/:id/seats`, `POST /reservations` con transacción, `FOR UPDATE` y `UNIQUE(showtime_id, seat_id)`. Probado con 6 peticiones simultáneas |
| 16 | Notificaciones internas | Tabla `notifications`. Se generan al reservar, al crear un estreno o un evento (según preferencias). Campana con contador y marcar como leído |
| 17 | Panel admin (películas, eventos, funciones y salas) | `/admin/*` y `AdminScreen` con KPIs, gráfica, formularios CRUD, búsqueda e importación desde TMDB y sincronización completa |
| 18 | Protección de rutas, hash, permisos y validación | Middlewares `auth` (401) y `admin` (403), contraseñas con scrypt, VineJS con mensajes en español y formato de error único |
| 19 | Git: ramas y commits | Ramas `feature/backend-api`, `feature/flutter-app`, `docs/project-documentation` y `feature/tmdb-integration` con merges `--no-ff` a `main`; commits convencionales |
| 20 | Diagramas, API, BD, manual y evidencias | `docs/architecture.md`, `docs/api`, `docs/database.md`, `docs/user-manual.md` y `docs/evidence/` |
| PLUS 02 | Boleto QR digital | Pase estilo wallet con QR firmado (HMAC), validación atómica en la entrada, bitácora de escaneos y estados ya usado y anulado |

## Pruebas automatizadas

- `backend`: `npm test` ejecuta 39 pruebas funcionales (5 de ellas para la integración con TMDB, con un cliente simulado) (Japa) contra la base `prism_test`.
- `frontend`: `flutter test` cubre la lectura de errores de la API, el parseo de modelos y el widget de estado vacío.

## Integración continua

`.github/workflows/ci.yml` corre en cada push y pull request: typecheck, lint y pruebas del backend contra un MySQL 8 de servicio, y formato, análisis, pruebas y build web del cliente Flutter.
