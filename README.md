# Prism — MOVIES APP

Proyecto final de la Unidad III, Desarrollo para Dispositivos Inteligentes (UTD).

**Prism** es una app de cine con identidad propia y estilo limpio de vidrio translúcido y colores neutros. Permite consultar la cartelera, los próximos estrenos con cuenta regresiva y tráiler, eventos y cines, y hacer una reserva simulada con selección de asientos. La reserva genera un **boleto digital con QR** (PLUS 02) que el personal valida en la entrada.

| Capa | Tecnología |
|---|---|
| App móvil | Flutter 3.44 / Dart 3.12 (Android, iOS y web) |
| API REST | AdonisJS 6 (TypeScript), Lucid ORM, VineJS, Auth con access tokens |
| Base de datos | MySQL 8 (Docker) |
| Diseño | Figma + prototipo HTML (`documentation/design`) |
| Pruebas | Japa (34 pruebas funcionales de la API) y flutter_test |

## Estructura

```
movies-app/
├── backend/          API AdonisJS (controladores, validadores, servicios, migraciones, seeders, pruebas)
├── frontend/         App Flutter (lib/core, models, state, widgets, screens)
├── documentation/
│   ├── design/           Especificación de diseño, plan y prototipo completo (HTML + capturas de Figma)
│   ├── api/              Endpoints y colección de Postman
│   ├── base-de-datos/    Diagrama ER y diccionario de datos
│   ├── diagramas/        Arquitectura y flujos (reserva, validación de boleto)
│   ├── evidencias/       Capturas de la app funcionando
│   ├── manual-usuario.md
│   └── requisitos.md     Cómo se cumple cada requisito
└── docker-compose.yml  MySQL 8 para desarrollo
```

## Instalación y ejecución

Requisitos: Node 22+, Docker, Flutter 3.44+.

### 1. Base de datos

```bash
docker compose up -d db
```

MySQL queda en `127.0.0.1:3307` con las bases `prism` y `prism_test`.

### 2. API

```bash
cd backend
npm install
cp .env.example .env
node ace generate:key
node ace migration:run
node ace db:seed
npm run dev
```

La API queda en `http://localhost:3333` (prueba con `GET /health`).

### 3. App Flutter

```bash
cd frontend
flutter pub get
flutter run -d chrome
```

Para un emulador Android, la API se alcanza en `10.0.2.2`:

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:3333
```

### Cuentas de prueba (creadas por el seeder)

| Rol | Correo | Contraseña |
|---|---|---|
| Administrador | admin@prism.test | Admin1234 |
| Usuario | demo@prism.test | Demo1234 |

Son datos ficticios de desarrollo. Las películas, los cines y las personas no son reales.

## Pruebas

```bash
cd backend && npm test        # 34 pruebas funcionales contra prism_test
cd frontend && flutter test   # pruebas de modelos y widgets
```

Las pruebas cubren registro e inicio de sesión, rutas protegidas (401) y de administrador (403), filtros del catálogo, favoritos, reseñas, la **doble reserva** (seis peticiones simultáneas por el mismo asiento: solo una gana) y la validación del boleto (válido, ya usado, alterado y anulado).

## PLUS 02: boleto digital con QR

- Al confirmar una reserva se emite un boleto con un QR `PRS1.<id>.<nonce>.<firma>`. La firma es un HMAC-SHA256 con la `APP_KEY`, así que un QR inventado o alterado se rechaza.
- El personal administrador lo valida con la cámara o con captura manual (`POST /admin/tickets/validate`).
- El paso de `active` a `used` es un `UPDATE` condicional y atómico: si el mismo QR se escanea dos veces, aunque sea al mismo tiempo, solo una lectura entra. Cada intento queda en la bitácora `ticket_scans`.

## Seguridad

- Las contraseñas se guardan con hash scrypt, y la API usa tokens de acceso con prefijo `prs_` que expiran en 30 días.
- Los middlewares `auth` y `admin` protegen las rutas y responden 401 o 403.
- Todas las entradas se validan con VineJS. Los errores siempre tienen la forma `{ error: { code, message, details } }`.
- Los secretos (`APP_KEY` y `TMDB_API_KEY` opcional) viven solo en `backend/.env`, que no se sube al repositorio.

## Flujo de Git

Se trabajó con ramas por fase (`feature/backend-api`, `feature/flutter-app` y `docs/project-documentation`), integradas a `main` con merge `--no-ff`, y commits convencionales (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
