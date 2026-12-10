# Functional Testing Report — Prism (MOVIES APP)

## 1. Introduction

A cinema app has to work at the moments that matter: a person must never pay for a seat that someone else already has, a ticket must never open the door twice, and a private route must never answer to a stranger. This report documents the tests that prove Prism behaves correctly in those cases and in the rest of its functionality.

Prism is a cinema application built with Flutter and Dart for the mobile client, AdonisJS 6 and TypeScript for the REST API, and MySQL 8 for the database. The movie catalog comes from The Movie Database (TMDB) API. The report is organized in seven parts: the test strategy, the test environment, the automated backend tests, the automated frontend tests, the manual end-to-end tests with their evidence, the continuous integration results, and the defects found during testing. It closes with a conclusion and the references.

## 2. Test strategy

The project uses three levels of testing. Each level answers a different question, so together they cover the code, the integration between the parts, and what a real user sees.

| Level | Tool | What it proves | Amount |
|---|---|---|---|
| Functional API tests | Japa (AdonisJS) against a real MySQL database | Every route returns the right data, status code and error format, and the business rules hold under concurrency | 39 tests in 6 suites |
| Frontend tests | flutter_test | API errors are read correctly, models parse the API JSON, and shared widgets render | 3 tests |
| Manual end-to-end tests | Web build of the app connected to the real API and TMDB data | Each mandatory module works for a real user, from the screen to the database | 18 cases |
| Static analysis | tsc, ESLint, Prettier, flutter analyze, dart format | The code compiles, follows the coding standards and has no lint issues | Both projects |

Three rules guided the tests. First, the API tests use a real MySQL database instead of mocks, because the most important rules (no double booking, one review per person, single-use tickets) are enforced by transactions and unique indexes, and only a real database proves them. Second, the external TMDB service is replaced by a fake client in tests, so the suite is fast, repeatable and does not depend on the network or on an API key. Third, every critical rule has a test that tries to break it, for example by sending six bookings for the same seat at the same time.

## 3. Test environment

| Component | Version or setting |
|---|---|
| Operating system | Ubuntu Linux (local) and ubuntu-latest (GitHub Actions) |
| Node.js | 22 |
| AdonisJS | 6, with Japa as the test runner |
| Database | MySQL 8.0 in Docker; tests use the separate database `prism_test` |
| Flutter / Dart | 3.44.3 / 3.12 |
| Browser for manual tests | Google Chrome, phone viewport of 393 × 852 px |
| Test data | Seeder with a demo user, an admin user, 3 cinemas, rooms with seats, and the TMDB catalog (fictional catalog in automated tests) |

The commands to run the automated tests are:

```bash
cd backend && npm test          # 39 functional API tests
cd frontend && flutter test     # 3 frontend tests
```

## 4. Automated backend tests

The API suite boots the application, migrates and seeds `prism_test`, and calls the real HTTP routes. The table lists every test case, grouped by module, with its expected result. All of them passed in the last run: **39 passed, 0 failed, in 5 seconds**.

| ID | Module | Test case | Expected result | Result |
|---|---|---|---|---|
| BT-01 | Authentication | Sign-up creates the user, the preferences and a token | 201 with user and token | Passed |
| BT-02 | Authentication | Repeated email and weak password | 422 with field messages in Spanish | Passed |
| BT-03 | Authentication | Login with a wrong password | 401 INVALID_CREDENTIALS | Passed |
| BT-04 | Authentication | Protected route without a token | 401 UNAUTHORIZED | Passed |
| BT-05 | Authentication | Logout revokes the token | The same token then gets 401 | Passed |
| BT-06 | Authentication | Passwords are stored hashed | The stored value is not the plain password | Passed |
| BT-07 | Catalog | Now playing list is paginated | Only now-showing movies, with page metadata | Passed |
| BT-08 | Catalog | Upcoming releases | Days until release and trailer URL included | Passed |
| BT-09 | Catalog | Filter by genre slug and search by title | Only matching movies | Passed |
| BT-10 | Catalog | Filter by year | Only movies released that year | Passed |
| BT-11 | Catalog | Invalid query parameters | 422 VALIDATION_ERROR | Passed |
| BT-12 | Catalog | Detail of a movie that does not exist | 404 with the standard error format | Passed |
| BT-13 | Catalog | Events, cinemas and showtimes by date | Lists filtered by type and date | Passed |
| BT-14 | Favorites | Add, add again, list and remove | Adding twice keeps one favorite (idempotent) | Passed |
| BT-15 | Favorites | Favorite a movie that does not exist | 404 | Passed |
| BT-16 | Reviews | Create a review | The movie average is recalculated; one review per person | Passed |
| BT-17 | Reviews | Rating out of range and short comment | 422 with field messages | Passed |
| BT-18 | Reviews | Review a movie that is not released yet | Rejected | Passed |
| BT-19 | Reviews | Edit someone else's review | 403 FORBIDDEN | Passed |
| BT-20 | Bookings | Book seats | 201 with a ticket and a notification | Passed |
| BT-21 | Bookings | Book a seat that is already sold | 409 SEATS_TAKEN with the conflicting seats | Passed |
| BT-22 | Bookings | Six simultaneous requests for the same seat | Exactly one 201; the other five get 409 | Passed |
| BT-23 | Bookings | More than 8 seats, repeated seats, seat from another room | 422 for each case | Passed |
| BT-24 | Bookings | Cancel a booking | Seats are released and the ticket becomes void | Passed |
| BT-25 | Administration | Normal user calls admin routes | 403 FORBIDDEN | Passed |
| BT-26 | Administration | Dashboard statistics | KPIs and 7-day chart data | Passed |
| BT-27 | Administration | Create an upcoming release | Users who asked for releases get a notification | Passed |
| BT-28 | Administration | Showtime that overlaps another in the same room | 409 ROOM_BUSY | Passed |
| BT-29 | Administration | Create a room | Its seats are generated automatically | Passed |
| BT-30 | PLUS 02 · QR ticket | First scan, then a second scan of the same QR | First valid; second rejected as already used | Passed |
| BT-31 | PLUS 02 · QR ticket | Tampered QR | 422 invalid, and the attempt is logged | Passed |
| BT-32 | PLUS 02 · QR ticket | Ticket of a cancelled booking | Rejected as void | Passed |
| BT-33 | PLUS 02 · QR ticket | Simultaneous scans of the same QR | Only one scan is valid | Passed |
| BT-34 | PLUS 02 · QR ticket | Validate without the admin role | 403 FORBIDDEN | Passed |
| BT-35 | TMDB | Map a movie detail | Mexican rating, Spanish trailer, cast and image URLs | Passed |
| BT-36 | TMDB | Movie without Mexican data | US rating converted (PG-13 → B) and safe defaults | Passed |
| BT-37 | TMDB | Sync twice and remove a movie from the list | No duplicates; the removed movie is archived | Passed |
| BT-38 | TMDB | Admin search and import; normal user tries the same | Admin imports; normal user gets 403 | Passed |
| BT-39 | TMDB | Sync without an API key | 503 TMDB_DISABLED with a clear message | Passed |

The race-condition tests (BT-22 and BT-33) are the most important ones. They fire the requests with `Promise.all`, so they reach the server at the same time, and they check that the database lock and the unique index let only one of them win.

## 5. Automated frontend tests

The Flutter tests check the pieces that every screen depends on. All of them passed: **3 passed, 0 failed**.

| ID | Test case | Expected result | Result |
|---|---|---|---|
| FT-01 | ApiException reads a 422 response | The error exposes the message of each field | Passed |
| FT-02 | Movie.fromJson parses the API JSON | Genres and rating are read correctly | Passed |
| FT-03 | EmptyState widget | It shows the title and the action button | Passed |

The frontend also passes `flutter analyze` with no issues, using stricter lint rules than the Flutter defaults (for example, every future must be awaited or marked as intentionally not awaited), and `dart format` with a line width of 120.

## 6. Manual end-to-end tests

The manual tests were run on the web build of the app, at the size of a phone screen, connected to the real API, the MySQL database and the live TMDB catalog for Mexico. Each case follows a real user from the screen to the database. The screenshots are in `docs/screenshots` and `docs/evidence`.

| ID | Module | Steps | Expected result | Result | Evidence |
|---|---|---|---|---|---|
| E2E-01 | Welcome and sign-up | Open the app, create an account with a weak password, then a valid one | Weak password marked in red with the reason; valid account enters the app | Passed | 01-welcome |
| E2E-02 | Login | Log in with the demo account | Home screen with the user's name | Passed | 02-login |
| E2E-03 | Now playing | Open Home | Real TMDB posters, rating, age rating and runtime | Passed | 02-home |
| E2E-04 | Genres | Tap a genre chip | The list shows only that genre | Passed | 02-home |
| E2E-05 | Movie detail and trailer | Open a movie, then Watch trailer | Synopsis, director, cast with photos, TMDB score; trailer opens on YouTube | Passed | 03-movie-detail, 04-cast |
| E2E-06 | Upcoming releases | Tap See all in Coming soon | Live countdown in days, hours, minutes and seconds | Passed | 05-coming-soon |
| E2E-07 | Search and filters | Search a title, filter by year and genre | Matching results; an empty state when nothing matches | Passed | 06-search |
| E2E-08 | Events | Open Events and filter by type | Festivals, premieres and marathons | Passed | 10-proximos-eventos |
| E2E-09 | Cinemas | Open Cinemas | Simulated map, distance, rooms and formats | Passed | 11-cines |
| E2E-10 | Showtimes | Tap Buy tickets and change the day | Showtimes grouped by cinema with format, language, seats left and price | Passed | 07-showtimes |
| E2E-11 | Seat selection | Select two seats | Seats marked with a check; total updated to $240 | Passed | 08-seat-map |
| E2E-12 | Booking | Confirm the booking | Confirmation with the booking code and a notification | Passed | 07-confirmacion |
| E2E-13 | QR ticket (PLUS 02) | Open My tickets and the ticket | Wallet-style pass with the QR, date, room and seats | Passed | 09-my-tickets, 10-qr-ticket |
| E2E-14 | Favorites and reviews | Add a favorite; write a 5-star review | Favorite listed; review shown and average updated | Passed | — |
| E2E-15 | Profile and notifications | Change preferences; open the bell | Preferences saved; unread counter and mark as read | Passed | 12-perfil-admin |
| E2E-16 | Administration | Log in as admin and open the panel | KPIs, 7-day chart and CRUD tabs | Passed | 11-admin-panel |
| E2E-17 | TMDB import | Admin taps Import and searches "Dune" | Live TMDB results; imported movies marked with a check | Passed | 12-tmdb-import |
| E2E-18 | Ticket validation (PLUS 02) | Admin scans a ticket, then scans it again | First: Access granted (green). Second: Ticket already used (red) | Passed | 14-validacion-valida, 15-validacion-ya-usado |

## 7. Continuous integration results

Every push to `main` and every pull request runs the GitHub Actions workflow `.github/workflows/ci.yml`. It has two jobs, and both must pass.

| Job | Steps | Last result |
|---|---|---|
| Backend (AdonisJS) | Start a MySQL 8 service, install, typecheck (tsc), lint (ESLint and Prettier), run the 39 tests | Success |
| Frontend (Flutter) | Install Flutter 3.44.3, check format, analyze, run the tests, build the web app | Success |

## 8. Defects found and fixed

Testing found real defects. Each one was fixed and is now covered by a test or by the CI.

| ID | Defect | Cause | Fix | Status |
|---|---|---|---|---|
| D-01 | The upcoming releases test failed when a new movie was added | The test depended on the order of the results | The test now checks the data, not the position | Fixed |
| D-02 | Validation messages appeared in English | A stale server process was still running | Messages are loaded globally in Spanish and the server was restarted | Fixed |
| D-03 | The tab bar covered the button of the detail screen | Secondary screens were pushed inside the tab navigator | Secondary screens open on the root navigator | Fixed |
| D-04 | The admin list showed gradients instead of posters | The poster URL was not passed to the image widget | The list now loads the TMDB poster | Fixed |
| D-05 | The "Sincronizar TMDB" button label was cut off | The label was too long for half the screen width | Shorter label | Fixed |
| D-06 | The CI could not connect to MySQL | MySQL 8 default authentication was not accepted by the driver | The CI user uses native password authentication | Fixed |
| D-07 | The CI failed on the Flutter analysis | The CI installed a newer Flutter than the project | The CI uses the project's Flutter version, 3.44.3 | Fixed |

## 9. Conclusion

The tests show that Prism meets its functional requirements and protects the rules that matter most. All 39 API tests and the 3 frontend tests pass, the 18 manual end-to-end cases pass on the real catalog, and the continuous integration repeats the automated checks on every change. The two riskiest situations for a cinema, two people buying the same seat and the same ticket being used twice, are tested with simultaneous requests and only one request wins in both.

The main lesson is that the most valuable tests are the ones that try to break a rule on purpose. Running them against a real database, and repeating them automatically on every change, is what makes it possible to change the code later without fear of breaking what already works.

## References

AdonisJS. (2026). *Testing* [AdonisJS 6 documentation]. https://docs.adonisjs.com/guides/testing/introduction

Flutter. (2026). *Testing Flutter apps*. https://docs.flutter.dev/testing/overview

Japa. (2026). *Japa documentation*. https://japa.dev/docs/introduction

GitHub. (2026). *GitHub Actions documentation*. https://docs.github.com/actions

Oracle. (2026). *MySQL 8.0 reference manual*. https://dev.mysql.com/doc/refman/8.0/en/

The Movie Database. (2026). *Getting started*. https://developer.themoviedb.org/docs/getting-started
