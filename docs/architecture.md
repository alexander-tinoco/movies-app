# Arquitectura y flujos

## Arquitectura general

```mermaid
flowchart TB
    subgraph App["App Flutter (Android / iOS / Web)"]
        UI[Pantallas] --> ST[AppState · Provider]
        ST --> API[Cliente HTTP · Bearer token]
    end
    API -- "JSON / HTTPS" --> R
    subgraph Backend["API AdonisJS 6"]
        R[Rutas] --> MW["Middleware: cors · bodyparser · auth · admin"]
        MW --> V[Validadores VineJS]
        V --> C[Controladores]
        C --> S["Servicios: Reservation · Ticket · Notification · Rating · TMDB"]
        C --> M[Modelos Lucid]
        S --> M
    end
    M --> DB[(MySQL 8)]
    S -- "HTTPS · api_key / Bearer v4" --> TMDB[(TMDB API v3)]
    CLI["node ace tmdb:sync"] --> S
```

- La app nunca habla con la base de datos ni con TMDB directamente; la llave de TMDB vive solo en `backend/.env`. Las imágenes sí se cargan desde el CDN público `image.tmdb.org`, que no requiere llave.
- Cada capa tiene una responsabilidad: los **validadores** rechazan datos inválidos (422), los **middlewares** controlan el acceso (401 o 403), los **servicios** concentran las reglas de negocio con transacciones, y los **controladores** solo coordinan.

## Sincronización con TMDB

```mermaid
sequenceDiagram
    participant C as Admin / CLI
    participant S as TmdbSyncService
    participant T as TMDB API
    participant D as MySQL
    C->>S: POST /admin/tmdb/sync o node ace tmdb:sync
    S->>T: GET /genre/movie/list (es-MX)
    S->>D: upsert genres por tmdb_id
    S->>T: GET /movie/now_playing y /movie/upcoming (región MX, N páginas)
    loop lotes de 5
        S->>T: GET /movie/{id}?append_to_response=videos,release_dates,credits
        S->>D: upsert movie (sinopsis, póster, backdrop, clasificación MX, tráiler, director, reparto)
    end
    S->>D: archiva películas que ya no están en cartelera
    S->>D: borra funciones futuras sin reservas de películas archivadas
    S->>D: rellena 7 días de funciones (4 horarios por sala)
    S-->>C: resumen {nowShowing, upcoming, created, updated, archived, showtimesCreated}
```

- La clasificación se toma de `release_dates` para MX; si no existe, se traduce la de EE. UU. (G→AA, PG→A, PG-13→B, R→B15, NC-17→C).
- El tráiler preferido es un *Trailer* de YouTube en español; si no hay, cualquier *Trailer* y al final un *Teaser*.
- Ante un 429 el cliente reintenta hasta 3 veces; sin llave la API responde 503 `TMDB_DISABLED` y el seeder usa un catálogo ficticio.

## Flujo de reserva sin doble venta

```mermaid
sequenceDiagram
    actor U as Usuario
    participant F as Flutter
    participant A as API
    participant D as MySQL
    U->>F: Elige función y asientos
    F->>A: GET /showtimes/:id/seats
    A-->>F: mapa (libre / ocupado / accesible)
    U->>F: Confirmar
    F->>A: POST /reservations {showtimeId, seatIds}
    A->>D: BEGIN · SELECT showtime FOR UPDATE
    A->>D: ¿asientos ya en reservation_seats?
    alt alguno ocupado
        A-->>F: 409 SEATS_TAKEN {seatIds}
        F-->>U: Marca en rojo y recarga el mapa
    else libres
        A->>D: INSERT reservation, reservation_seats (UNIQUE), ticket, notification
        A->>D: COMMIT
        A-->>F: 201 reserva + boleto
        F-->>U: Confirmación y "Ver mi boleto"
    end
```

Las peticiones a la misma función esperan su turno por el bloqueo de fila. Si aun así dos llegan a insertar el mismo asiento, el índice `UNIQUE(showtime_id, seat_id)` rechaza la segunda y la API responde 409. La prueba funcional lanza 6 peticiones simultáneas por un asiento y verifica que solo una obtiene 201.

## Flujo del boleto QR (PLUS 02)

```mermaid
sequenceDiagram
    actor U as Usuario
    actor P as Personal (admin)
    participant F as Flutter
    participant A as API
    participant D as MySQL
    U->>F: Abre "Ver mi boleto"
    F->>A: GET /reservations/:id/ticket
    A-->>F: qrPayload = PRS1.id.nonce.HMAC
    F-->>U: Pase con QR
    P->>F: Escanea el QR (cámara o manual)
    F->>A: POST /admin/tickets/validate {payload, gate}
    A->>A: Verifica la firma HMAC (si no coincide: invalid)
    A->>D: UPDATE tickets SET status='used' WHERE id=? AND status='active'
    alt 1 fila afectada
        A-->>F: 200 valid
    else 0 filas
        A-->>F: 409 already_used / void
    end
    A->>D: INSERT ticket_scans (resultado)
```

## Navegación de la app

```mermaid
flowchart TD
    W[Bienvenida] --> L[Login] & R[Registro]
    L & R --> T{{Tab bar}}
    T --> H[Inicio] & B[Buscar] & BO[Boletos] & FA[Favoritos] & PE[Perfil]
    H --> D[Detalle] --> HO[Horarios] --> AS[Asientos] --> CO[Confirmación] --> QR[Boleto QR]
    H --> UP[Próximos estrenos] & EV[Eventos] & CI[Cines y salas] & N[Notificaciones]
    D --> RE[Reseñas]
    BO --> QR
    PE --> AD[Panel admin] --> VA[Validar boleto]
    AD --> FO[Formularios: película, evento, función, sala]
```
