# Prism — Movies App

A full-stack cinema app: a **Flutter** client for Android, iOS and the web, a **REST API built with AdonisJS 6**, and a **MySQL 8** database. The movie catalog, posters, trailers, cast and release dates come from **[The Movie Database (TMDB)](https://www.themoviedb.org/)**. Users browse what's showing, count down to upcoming releases, pick seats on a live seat map, and get a signed **QR ticket shaped like a wallet pass**. Staff scan that ticket at the door, and a ticket can only be used once.

It's the final project (Third Partial) of *Development for Smart Devices*, group 10°A BIS, at the Universidad Tecnológica de Durango (UTD), taught by Eng. Luis Ángel Martínez Vargas. The app's interface is in Spanish (es-MX).

## Team

| Member | GitHub | Main areas |
|---|---|---|
| Alexander Tinoco Sanchez | [@alexander-tinoco](https://github.com/alexander-tinoco) | Team lead, backend architecture, TMDB integration, CI |
| Jose Luis Guzman Perez | | Flutter screens and navigation |
| Ricardo Rodriguez Alarcon | | Database design, migrations and seeders |
| Bruno Sebastian Diaz Galvan | | Testing, documentation and PLUS 02 demo |

Each member's work is visible in the commit history and in the feature branches (`feature/*`, `docs/*`).

## Project status

| | |
|---|---|
| CI | [![CI](https://github.com/alexander-tinoco/movies-app/actions/workflows/ci.yml/badge.svg)](https://github.com/alexander-tinoco/movies-app/actions/workflows/ci.yml) |
| License | [![MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE) |
| Backend tests | 39 functional tests (Japa) against a real MySQL database, including 6 parallel requests racing for one seat |
| Frontend tests | `flutter test` (API errors, model parsing, widgets) |
| Static analysis | `tsc --noEmit`, ESLint and Prettier on the API; `flutter analyze` with stricter lints and `dart format` on the app. All clean |
| Platforms | Android, iOS, web |
| Data source | TMDB API v3 (es-MX, region MX), synced to the local database |

![Flutter](https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white)
![AdonisJS](https://img.shields.io/badge/AdonisJS-6-5A45FF?logo=adonisjs&logoColor=white)
![TypeScript](https://img.shields.io/badge/TypeScript-5-3178C6?logo=typescript&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-8-4479A1?logo=mysql&logoColor=white)
![TMDB](https://img.shields.io/badge/data-TMDB-01B4E4?logo=themoviedatabase&logoColor=white)

## Screenshots

Captured from the web build with the live TMDB catalog (Mexico, December 2026).

| Welcome | Now showing | Movie detail | Cast and TMDB score |
|---|---|---|---|
| ![Welcome](docs/screenshots/01-welcome.jpg) | ![Home](docs/screenshots/02-home.jpg) | ![Detail](docs/screenshots/03-movie-detail.jpg) | ![Cast](docs/screenshots/04-cast.jpg) |

| Coming soon | Search | Showtimes | Seat map |
|---|---|---|---|
| ![Coming soon](docs/screenshots/05-coming-soon.jpg) | ![Search](docs/screenshots/06-search.jpg) | ![Showtimes](docs/screenshots/07-showtimes.jpg) | ![Seats](docs/screenshots/08-seat-map.jpg) |

| My tickets | QR ticket (PLUS 02) | Admin panel | Import from TMDB |
|---|---|---|---|
| ![Tickets](docs/screenshots/09-my-tickets.jpg) | ![Ticket](docs/screenshots/10-qr-ticket.jpg) | ![Admin](docs/screenshots/11-admin-panel.jpg) | ![TMDB import](docs/screenshots/12-tmdb-import.jpg) |

More captures, including ticket validation (valid and already used), are in [`docs/evidence`](docs/evidence).

The design system (tokens, components and 20 screens) is in [`docs/design`](docs/design), including a [clickable HTML prototype](docs/design/prototype/prism-prototipo-completo.html).

## What it does

**For moviegoers**
- **Now showing and coming soon**, synced from TMDB, with live release countdowns and YouTube trailers.
- **Search** by title, year and genre, plus genre chips on the home screen.
- **Movie detail**: synopsis, Mexican age rating, runtime, director, cast with photos, TMDB score and the community's rating.
- **Showtimes** for the next 7 days, grouped by cinema and room format (2D, 3D, IMAX, 4DX, VIP).
- **Seat selection** on a live map (free, taken, accessible). Two people can't book the same seat, even at the same millisecond.
- **QR ticket** shaped like a wallet pass, signed with HMAC-SHA256.
- **Favorites, reviews** (1–5 stars, one per person), **events**, **cinemas** with simulated locations, a **profile** with preferences, and **in-app notifications**.

**For staff (admin role)**
- Dashboard with KPIs and a sales chart.
- CRUD for movies, events, showtimes and rooms.
- **Search TMDB and import** any movie, or **sync the whole catalog** with one button.
- **Ticket validation** by camera or manual entry. A reused, altered or voided ticket is rejected and logged.

## Architecture

```mermaid
flowchart LR
    subgraph App["Flutter app · Android / iOS / Web"]
        UI[Screens] --> ST[AppState · Provider]
        ST --> HC[HTTP client · Bearer token]
    end
    HC -- JSON --> RT
    UI -. posters .-> CDN[(image.tmdb.org)]
    subgraph API["AdonisJS 6 API"]
        RT[Routes] --> MW["Middleware · auth · admin"]
        MW --> VA[VineJS validators]
        VA --> CT[Controllers]
        CT --> SV["Services · Reservation · Ticket · Schedule · TMDB sync"]
        CT --> MD[Lucid models]
        SV --> MD
    end
    MD --> DB[(MySQL 8)]
    SV -- "api_key / Bearer v4" --> TMDB[(TMDB API v3)]
    CLI["node ace tmdb:sync"] --> SV
```

| Layer | Responsibility | Where |
|---|---|---|
| Screens | Layout and user interaction only | `frontend/lib/screens` |
| State | Session, cached catalog and typed API calls | `frontend/lib/state/app_state.dart` |
| HTTP client | Bearer token, timeouts and one error type (`ApiException`) | `frontend/lib/core/api.dart` |
| Routes and middleware | Access control: 401 without a session, 403 without the admin role | `backend/start/routes.ts`, `backend/app/middleware` |
| Validators | Reject bad input with 422 and Spanish messages | `backend/app/validators` |
| Services | Business rules inside transactions (bookings, tickets, schedule, TMDB) | `backend/app/services` |
| Models and migrations | 16 domain tables with foreign keys, unique indexes and checks | `backend/app/models`, `backend/database/migrations` |

The TMDB key never reaches the app. The API calls TMDB, stores what it needs in MySQL, and the app only talks to the API. Posters and backdrops load straight from TMDB's public image CDN, which doesn't need a key.

### Booking without double-selling

```mermaid
sequenceDiagram
    participant F as Flutter
    participant A as API
    participant D as MySQL
    F->>A: POST /reservations {showtimeId, seatIds}
    A->>D: BEGIN · SELECT showtime FOR UPDATE
    A->>D: any of these seats already booked?
    alt taken
        A-->>F: 409 SEATS_TAKEN {seatIds}
    else free
        A->>D: INSERT reservation + seats (UNIQUE showtime_id, seat_id) + ticket
        A->>D: COMMIT
        A-->>F: 201 reservation + ticket
    end
```

Requests for the same showtime wait on the row lock. If two still try to insert the same seat, the `UNIQUE(showtime_id, seat_id)` index rejects the second one. A functional test fires 6 requests at once for one seat and checks that exactly one gets a 201.

### Data model

```mermaid
erDiagram
    users ||--o| user_preferences : has
    users ||--o{ reservations : makes
    users ||--o{ favorites : saves
    users ||--o{ reviews : writes
    users ||--o{ notifications : receives
    genres }o--o{ movies : classifies
    movies ||--o{ showtimes : "is screened in"
    movies ||--o{ reviews : gets
    movies ||--o{ events : "may feature"
    cinemas ||--o{ rooms : has
    rooms ||--o{ seats : has
    rooms ||--o{ showtimes : hosts
    showtimes ||--o{ reservations : sells
    reservations ||--o{ reservation_seats : holds
    seats ||--o{ reservation_seats : "booked as"
    reservations ||--|| tickets : issues
    tickets ||--o{ ticket_scans : logs
```

Every column is described in [`docs/database.md`](docs/database.md).

### Navigation map

```mermaid
flowchart TD
    W[Welcome] --> L[Log in] & R[Sign up]
    L & R --> T{{Tab bar}}
    T --> H[Home] & S[Search] & TK[Tickets] & FV[Favorites] & P[Profile]
    H --> D[Movie detail] --> SH[Showtimes] --> SE[Seats] --> C[Confirmation] --> Q[QR ticket]
    H --> UP[Coming soon] & EV[Events] & CI[Cinemas] & N[Notifications]
    D --> RV[Reviews]
    TK --> Q
    P --> AD[Admin panel] --> VT[Validate ticket]
    AD --> IM[Import from TMDB]
    AD --> FM[Movie · event · showtime · room forms]
```

## Repository layout

```
movies-app/
├── backend/               AdonisJS 6 API (see backend/README.md)
├── frontend/              Flutter app (see frontend/README.md)
├── docs/
│   ├── api/               Endpoint reference and Postman collection
│   ├── design/            Design spec, plan and HTML prototype with screen captures
│   ├── screenshots/       README screenshots with live TMDB data
│   ├── evidence/          Course evidence: every flow, including ticket validation
│   ├── pdf/               The documentation as APA-formatted PDFs
│   ├── architecture.md    Architecture, TMDB sync, booking and ticket flows
│   ├── database.md        ER diagram and data dictionary
│   ├── requirements.md    How each course requirement is met
│   └── user-manual.md     User manual
├── .github/workflows/     CI: API typecheck, lint and tests on MySQL; Flutter format, analyze, test and web build
└── docker-compose.yml     MySQL 8 for local development
```

## Running it

You need Node 22+, Docker, Flutter 3.44+ and a free TMDB API key ([how to get one](https://developer.themoviedb.org/docs/getting-started)).

**1. Database**

```bash
docker compose up -d db
```

MySQL listens on `127.0.0.1:3307` with two databases: `prism` and `prism_test`.

**2. API**

```bash
cd backend
npm install
cp .env.example .env        # then set TMDB_API_KEY (v3 key or v4 read token)
node ace generate:key
node ace migration:run
node ace db:seed            # pulls the catalog from TMDB and builds 7 days of showtimes
npm run dev
```

The API runs on `http://localhost:3333`; try `GET /health`. Run `node ace tmdb:sync` any time to refresh the catalog. Without a TMDB key, the seeder falls back to a small fictional catalog so the app still works offline.

**3. App**

```bash
cd frontend
flutter pub get
flutter run -d chrome
```

On an Android emulator, point the app at the host machine:

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:3333
```

**Demo accounts** (created by the seeder, development only)

| Role | Email | Password |
|---|---|---|
| Admin | admin@prism.test | Admin1234 |
| User | demo@prism.test | Demo1234 |

## Tests

```bash
cd backend && npm test        # 39 functional tests against prism_test
cd frontend && flutter test
```

The full test report, with every case, its expected result and the manual end-to-end checks, is in [`docs/testing.md`](docs/testing.md) and as a PDF in [`docs/pdf/06-testing-report.pdf`](docs/pdf/06-testing-report.pdf).

The backend suite covers sign-up and login, protected routes (401) and admin routes (403), catalog filters, favorites, reviews, the double-booking race, ticket validation (valid, already used, tampered, voided), and the TMDB sync with a fake TMDB client (mapping, rating fallback, idempotency, archiving, import, search and the 503 without a key).

## PLUS 02: QR ticket

- Each booking issues a ticket whose QR holds `PRS1.<id>.<nonce>.<signature>`. The signature is an HMAC-SHA256 over the ticket, so a made-up or edited QR is rejected.
- Staff validate it with the camera or by typing it in (`POST /admin/tickets/validate`).
- Going from `active` to `used` is one conditional `UPDATE`. If the same QR is scanned twice, even at the same moment, only one scan gets in. Every attempt is logged in `ticket_scans`.

## Security

- Passwords are hashed with scrypt. Sessions use opaque access tokens (prefix `prs_`) that expire after 30 days and are revoked on logout.
- Every input is validated with VineJS. Every error has the same shape: `{ "error": { "code", "message", "details" } }`.
- Secrets (`APP_KEY`, `TMDB_API_KEY`) live only in `backend/.env`, which git ignores.

## Documentation

The full documentation (requirements, architecture, database, API and user manual) is in [`docs/`](docs), and as APA-formatted PDFs in [`docs/pdf`](docs/pdf).

## Attribution

This product uses the TMDB API but is not endorsed or certified by TMDB. Movie data and images belong to TMDB and their respective owners.

## License

[MIT](LICENSE) © 2026 Alexander Tinoco Sanchez, Jose Luis Guzman Perez, Ricardo Rodriguez Alarcon and Bruno Sebastian Diaz Galvan
