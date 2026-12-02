# API REST de Prism

URL base en desarrollo: `http://localhost:3333`. Todas las respuestas son JSON.

**Autenticación.** Las rutas protegidas reciben el encabezado `Authorization: Bearer <token>`. El token lo devuelven `POST /auth/register` y `POST /auth/login`.

**Errores.** Todos tienen la misma forma:

```json
{ "error": { "code": "SEATS_TAKEN", "message": "Uno o más asientos ya fueron reservados.", "details": { "seatIds": [41] } } }
```

| Código HTTP | Cuándo |
|---|---|
| 401 `UNAUTHORIZED` / `INVALID_CREDENTIALS` | Falta el token, es inválido o las credenciales son incorrectas |
| 403 `FORBIDDEN` | La ruta es de administrador, o la reseña es de otra persona |
| 404 `NOT_FOUND` | El recurso no existe |
| 409 `SEATS_TAKEN`, `REVIEW_EXISTS`, `ROOM_BUSY`, `HAS_BOOKINGS`… | Conflicto de estado |
| 422 `VALIDATION_ERROR` | Datos inválidos. `details` trae `[{ field, message, rule }]` en español |

**Paginación.** Las listas de películas responden `{ meta: { total, perPage, currentPage, lastPage }, data: [...] }`.

## Públicas

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/health` | Estado de la API |
| POST | `/auth/register` | `{ fullName, email, password, genreIds? }` → `201 { user, token }`. La contraseña necesita 8 caracteres o más, con una mayúscula y un número |
| POST | `/auth/login` | `{ email, password }` → `{ user, token }` |
| GET | `/genres` | Géneros |
| GET | `/movies` | Catálogo. Query: `genre` (slug o id), `year`, `status`, `sort` (`popularity`, `release`, `rating` o `title`), `page`, `perPage` (máximo 50) |
| GET | `/movies/now-showing` | Cartelera actual (mismos filtros) |
| GET | `/movies/upcoming` | Próximos estrenos ordenados por fecha, con `daysUntilRelease` y `trailerUrl` |
| GET | `/movies/search?q=` | Búsqueda por título, combinable con `genre` y `year` |
| GET | `/movies/:id` | Detalle. Con token agrega `isFavorite` y `myReview` |
| GET | `/movies/:id/reviews` | Reseñas paginadas |
| GET | `/events` | Eventos próximos. Query: `type` (`festival`, `premiere`, `marathon` o `special`), `cinemaId`, `includePast` |
| GET | `/events/:id` | Detalle del evento |
| GET | `/cinemas` | Cines con ubicación simulada (`latitude`, `longitude`) y sus salas |
| GET | `/cinemas/:id` | Detalle del cine |
| GET | `/showtimes` | Funciones. Query: `movieId`, `cinemaId`, `date=YYYY-MM-DD` (día local). Incluye `capacity` y `availableSeats` |
| GET | `/showtimes/:id` | Detalle de la función |
| GET | `/showtimes/:id/seats` | Mapa de la sala: `seats[]` con `label`, `type` (`standard`, `accessible` o `vip`) y `status` (`available` o `taken`) |

## Usuario con sesión

| Método | Ruta | Descripción |
|---|---|---|
| POST | `/auth/logout` | Revoca el token actual → 204 |
| GET | `/auth/me` | Usuario actual |
| GET | `/users/me` | Perfil, preferencias, géneros favoritos y estadísticas |
| PUT | `/users/me` | `{ fullName?, preferredCinemaId?, notifyReleases?, notifyEvents?, notifyPromotions?, genreIds? }` |
| GET | `/favorites` | Películas favoritas |
| POST | `/favorites` | `{ movieId }` → 201. Si ya existe responde 200, así que repetirla no duplica |
| DELETE | `/favorites/:movieId` | Quitar → 204 |
| POST | `/reviews` | `{ movieId, rating 1–5, comment 10–1000 }` → 201. Una por persona y película (409). No se aceptan para estrenos futuros (422) |
| PUT | `/reviews/:id` | Editar la propia (403 si es de otra persona) |
| DELETE | `/reviews/:id` | Eliminar la propia → 204 |
| POST | `/reservations` | `{ showtimeId, seatIds[1..8] }` → 201 con el boleto. 409 `SEATS_TAKEN` si algún asiento ya se vendió |
| GET | `/reservations/me` | Mis reservas, con función, asientos y estado del boleto |
| GET | `/reservations/:id` | Detalle (solo el dueño o un administrador) |
| POST | `/reservations/:id/cancel` | Cancela, libera los asientos y anula el boleto |
| GET | `/reservations/:id/ticket` | **PLUS 02**: datos del pase y `qrPayload` firmado |
| GET | `/notifications/me` | Avisos internos y `meta.unread`. Query: `unread=true` |
| PATCH | `/notifications/:id/read` | Marcar como leído |
| PATCH | `/notifications/read-all` | Marcar todos como leídos |

## Administración (`auth` + `admin`; si no eres admin, 403)

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/admin/stats` | KPIs, reservas de los últimos 7 días, top de películas y escaneos |
| GET | `/admin/movies` | Todas las películas, incluidas las archivadas |
| POST | `/admin/movies` | Crear. Si es `upcoming`, avisa a quien activó "estrenos" |
| PUT | `/admin/movies/:id` | Editar (incluye `genreIds`) |
| DELETE | `/admin/movies/:id` | Borrar. Si ya tiene reservas, se archiva |
| GET | `/admin/tmdb/search?q=` | Busca en TMDB; cada resultado trae `tmdbId`, `title`, `releaseDate`, `posterUrl` e `imported` |
| POST | `/admin/movies/import-tmdb` | `{ tmdbId }`. Crea (201) o actualiza (200) la película con todos sus datos de TMDB |
| POST | `/admin/tmdb/sync` | `{ pages? }` (1–5). Sincroniza géneros, cartelera, estrenos y funciones; devuelve el resumen |
| POST | `/admin/events` | Crear evento. Avisa a quien activó "eventos" |
| PUT / DELETE | `/admin/events/:id` | Editar o eliminar |
| POST | `/admin/showtimes` | `{ movieId, roomId, startsAt, language, price }`. 409 `ROOM_BUSY` si se empalma con otra función (duración + 20 min de limpieza) |
| PUT | `/admin/showtimes/:id` | Editar. No se puede mover una función con boletos vendidos |
| DELETE | `/admin/showtimes/:id` | Solo si no tiene reservas |
| GET | `/admin/rooms` | Salas |
| POST | `/admin/rooms` | `{ cinemaId, name, format, rowsCount, seatsPerRow, accessibleSeats? }`. Genera los asientos |
| PUT / DELETE | `/admin/rooms/:id` | Editar nombre y formato, o eliminar si no tiene funciones |
| POST | `/admin/cinemas` | Crear un cine con ubicación |
| POST | `/admin/tickets/validate` | **PLUS 02**: `{ payload, gate? }`. Responde `200 valid`, `409 already_used`, `409 void` o `422 invalid` |
| GET | `/admin/tickets/scans` | Bitácora de los últimos 50 escaneos |

Las tres rutas de TMDB requieren `TMDB_API_KEY` en `backend/.env`; sin ella responden 503 `TMDB_DISABLED`. Una llave rechazada por TMDB responde 502 `TMDB_UNAUTHORIZED`.

## Postman

Importa `prism.postman_collection.json`. La petición **Login demo** guarda `{{token}}` y **Login admin** guarda `{{adminToken}}` de forma automática. Antes de **Reservar**, consulta `GET /showtimes/:id/seats` y usa ids de asientos libres de esa función (los ids dependen del seeder).
