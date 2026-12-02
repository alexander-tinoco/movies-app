# Base de datos

MySQL 8, `utf8mb4`. Hay 11 migraciones en `backend/database/migrations` (versionadas y reversibles), y los datos de demostración están en `backend/database/seeders/main_seeder.ts`.

## Diagrama entidad-relación

```mermaid
erDiagram
    users ||--o| user_preferences : tiene
    users }o--o{ genres : "user_genres"
    users ||--o{ favorites : guarda
    users ||--o{ reviews : escribe
    users ||--o{ reservations : hace
    users ||--o{ notifications : recibe
    users ||--o{ auth_access_tokens : "inicia sesión"
    cinemas ||--o{ rooms : tiene
    rooms ||--o{ seats : tiene
    rooms ||--o{ showtimes : programa
    movies }o--o{ genres : "movie_genres"
    movies ||--o{ showtimes : proyecta
    movies ||--o{ reviews : recibe
    movies ||--o{ favorites : ""
    cinemas ||--o{ events : sede
    movies ||--o{ events : ""
    showtimes ||--o{ reservations : ""
    reservations ||--o{ reservation_seats : incluye
    seats ||--o{ reservation_seats : ""
    showtimes ||--o{ reservation_seats : ""
    reservations ||--|| tickets : genera
    tickets ||--o{ ticket_scans : "se escanea"

    users {
        int id PK
        string full_name
        string email UK
        string password "hash scrypt"
        enum role "user o admin"
    }
    user_preferences {
        int user_id PK, FK
        int preferred_cinema_id FK
        bool notify_releases
        bool notify_events
        bool notify_promotions
    }
    genres {
        int id PK
        string name UK
        string slug UK
    }
    movies {
        int id PK
        int tmdb_id UK
        string title
        text synopsis
        enum classification
        int duration_minutes
        date release_date
        string trailer_url
        string art_palette
        decimal rating_avg
        int ratings_count
        enum status
    }
    cinemas {
        int id PK
        string name UK
        string address
        decimal latitude
        decimal longitude
    }
    rooms {
        int id PK
        int cinema_id FK
        string name
        enum format
        int rows_count
        int seats_per_row
    }
    seats {
        int id PK
        int room_id FK
        string row_label
        int number
        enum type "standard, accessible o vip"
    }
    showtimes {
        int id PK
        int movie_id FK
        int room_id FK
        datetime starts_at
        enum language
        decimal price
    }
    reservations {
        int id PK
        int user_id FK
        int showtime_id FK
        string code UK
        enum status
        int seats_count
        decimal total
    }
    reservation_seats {
        int id PK
        int reservation_id FK
        int showtime_id FK
        int seat_id FK
        decimal price
    }
    tickets {
        int id PK
        int reservation_id UK
        string nonce UK
        enum status "active, used o void"
        datetime used_at
        int used_by
        string used_gate
    }
    ticket_scans {
        int id PK
        int ticket_id FK
        int scanned_by FK
        enum result
        string gate
    }
    favorites {
        int id PK
        int user_id FK
        int movie_id FK
    }
    reviews {
        int id PK
        int user_id FK
        int movie_id FK
        tinyint rating "1-5"
        text comment
    }
    events {
        int id PK
        string title
        enum type
        int cinema_id FK
        int movie_id FK
        datetime starts_at
        datetime ends_at
        int capacity
    }
    notifications {
        int id PK
        int user_id FK
        enum type
        string title
        text body
        json data
        datetime read_at
    }
```

## Reglas de integridad importantes

| Regla | Cómo se garantiza |
|---|---|
| Un asiento no se vende dos veces en la misma función | `UNIQUE(showtime_id, seat_id)` en `reservation_seats`, más una transacción con `SELECT … FOR UPDATE` sobre la función |
| Una reseña por usuario y película | `UNIQUE(user_id, movie_id)` en `reviews`. La calificación usa `CHECK (rating BETWEEN 1 AND 5)` |
| Un favorito por usuario y película | `UNIQUE(user_id, movie_id)` en `favorites` |
| No hay dos funciones a la misma hora en una sala | `UNIQUE(room_id, starts_at)`. Además, la API rechaza los empalmes considerando la duración |
| Un asiento existe una sola vez por sala | `UNIQUE(room_id, row_label, number)` |
| Un boleto por reserva | `UNIQUE(reservation_id)` en `tickets` |
| Al borrar un cine se borran sus salas y asientos | `ON DELETE CASCADE` |
| Al borrar un cine preferido, la preferencia queda vacía | `ON DELETE SET NULL` |

## Diccionario de datos

| Tabla | Propósito |
|---|---|
| `users` | Cuentas. `role` distingue usuario y administrador. La contraseña se guarda con hash scrypt |
| `auth_access_tokens` | Tokens de acceso (hash), con expiración de 30 días |
| `user_preferences` | Cine preferido y qué avisos recibir |
| `user_genres` | Géneros favoritos del usuario |
| `genres` | Catálogo de géneros (nombre y slug para filtros) |
| `movies` | Películas. `status`: `now_showing`, `upcoming` o `archived`. `rating_avg` y `ratings_count` se recalculan con cada reseña |
| `movie_genres` | Relación N:M entre películas y géneros |
| `cinemas` | Cines con ubicación simulada (latitud y longitud) |
| `rooms` | Salas con formato (`2D`, `3D`, `IMAX`, `VIP` o `4DX`) y tamaño |
| `seats` | Asientos generados por sala. `type` marca los accesibles y VIP |
| `showtimes` | Funciones: película, sala, fecha y hora en UTC, idioma y precio |
| `reservations` | Reservas simuladas con código `PRS-XXXX-XX`, estado y total |
| `reservation_seats` | Asientos de cada reserva, con precio al momento de la compra |
| `tickets` | Boleto digital (PLUS 02): `nonce` secreto, estado y datos de uso |
| `ticket_scans` | Bitácora de cada intento de validación y su resultado |
| `favorites` | Películas guardadas |
| `reviews` | Reseñas con estrellas de 1 a 5 y comentario |
| `events` | Festivales, preestrenos, maratones y funciones especiales |
| `notifications` | Avisos internos (`release`, `event`, `reservation` o `system`) con `read_at` |

## Índices

- `movies(title)`, `movies(release_date)` y `movies(status)`: búsqueda, estrenos y filtros.
- `showtimes(movie_id, starts_at)`: horarios de una película por fecha.
- `reviews(movie_id, created_at)`: reseñas recientes.
- `notifications(user_id, read_at)`: contador de avisos sin leer.
