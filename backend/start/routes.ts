/*
|--------------------------------------------------------------------------
| Rutas de la API de Prism (MOVIES APP)
|--------------------------------------------------------------------------
| Públicas: catálogo, eventos, cines y funciones.
| Con sesión (auth): perfil, favoritos, reseñas, reservas, boleto y avisos.
| Admin (auth + admin): gestión de películas, eventos, funciones, salas y
| validación de boletos (PLUS 02).
*/
import router from '@adonisjs/core/services/router'
import { middleware } from '#start/kernel'

const AuthController = () => import('#controllers/auth_controller')
const UsersController = () => import('#controllers/users_controller')
const GenresController = () => import('#controllers/genres_controller')
const MoviesController = () => import('#controllers/movies_controller')
const EventsController = () => import('#controllers/events_controller')
const CinemasController = () => import('#controllers/cinemas_controller')
const ShowtimesController = () => import('#controllers/showtimes_controller')
const FavoritesController = () => import('#controllers/favorites_controller')
const ReviewsController = () => import('#controllers/reviews_controller')
const ReservationsController = () => import('#controllers/reservations_controller')
const NotificationsController = () => import('#controllers/notifications_controller')
const AdminStatsController = () => import('#controllers/admin/stats_controller')
const AdminMoviesController = () => import('#controllers/admin/movies_controller')
const AdminEventsController = () => import('#controllers/admin/events_controller')
const AdminShowtimesController = () => import('#controllers/admin/showtimes_controller')
const AdminRoomsController = () => import('#controllers/admin/rooms_controller')
const AdminCinemasController = () => import('#controllers/admin/cinemas_controller')
const AdminTicketsController = () => import('#controllers/admin/tickets_controller')

router.get('/', () => ({ name: 'Prism API', version: '1.0.0', docs: '/health' }))
router.get('/health', () => ({ status: 'ok', time: new Date().toISOString() }))

// Autenticación
router
  .group(() => {
    router.post('/register', [AuthController, 'register'])
    router.post('/login', [AuthController, 'login'])
    router.post('/logout', [AuthController, 'logout']).use(middleware.auth())
    router.get('/me', [AuthController, 'me']).use(middleware.auth())
  })
  .prefix('/auth')

// Catálogo público
router.get('/genres', [GenresController, 'index'])
router
  .group(() => {
    router.get('/', [MoviesController, 'index'])
    router.get('/now-showing', [MoviesController, 'nowShowing'])
    router.get('/upcoming', [MoviesController, 'upcoming'])
    router.get('/search', [MoviesController, 'search'])
    router.get('/:id', [MoviesController, 'show']).where('id', router.matchers.number())
    router.get('/:id/reviews', [MoviesController, 'reviews']).where('id', router.matchers.number())
  })
  .prefix('/movies')
router.get('/events', [EventsController, 'index'])
router.get('/events/:id', [EventsController, 'show']).where('id', router.matchers.number())
router.get('/cinemas', [CinemasController, 'index'])
router.get('/cinemas/:id', [CinemasController, 'show']).where('id', router.matchers.number())
router.get('/showtimes', [ShowtimesController, 'index'])
router.get('/showtimes/:id', [ShowtimesController, 'show']).where('id', router.matchers.number())
router
  .get('/showtimes/:id/seats', [ShowtimesController, 'seats'])
  .where('id', router.matchers.number())

// Usuario con sesión
router
  .group(() => {
    router.get('/users/me', [UsersController, 'show'])
    router.put('/users/me', [UsersController, 'update'])

    router.get('/favorites', [FavoritesController, 'index'])
    router.post('/favorites', [FavoritesController, 'store'])
    router
      .delete('/favorites/:movieId', [FavoritesController, 'destroy'])
      .where('movieId', router.matchers.number())

    router.post('/reviews', [ReviewsController, 'store'])
    router.put('/reviews/:id', [ReviewsController, 'update']).where('id', router.matchers.number())
    router
      .delete('/reviews/:id', [ReviewsController, 'destroy'])
      .where('id', router.matchers.number())

    router.post('/reservations', [ReservationsController, 'store'])
    router.get('/reservations/me', [ReservationsController, 'mine'])
    router
      .get('/reservations/:id', [ReservationsController, 'show'])
      .where('id', router.matchers.number())
    router
      .post('/reservations/:id/cancel', [ReservationsController, 'cancel'])
      .where('id', router.matchers.number())
    router
      .get('/reservations/:id/ticket', [ReservationsController, 'ticket'])
      .where('id', router.matchers.number())

    router.get('/notifications/me', [NotificationsController, 'index'])
    router.patch('/notifications/read-all', [NotificationsController, 'readAll'])
    router
      .patch('/notifications/:id/read', [NotificationsController, 'read'])
      .where('id', router.matchers.number())
  })
  .use(middleware.auth())

// Administración
router
  .group(() => {
    router.get('/stats', [AdminStatsController, 'index'])

    router.get('/movies', [AdminMoviesController, 'index'])
    router.post('/movies', [AdminMoviesController, 'store'])
    router.post('/movies/import-tmdb', [AdminMoviesController, 'importTmdb'])
    router.get('/tmdb/search', [AdminMoviesController, 'searchTmdb'])
    router.post('/tmdb/sync', [AdminMoviesController, 'syncTmdb'])
    router
      .put('/movies/:id', [AdminMoviesController, 'update'])
      .where('id', router.matchers.number())
    router
      .delete('/movies/:id', [AdminMoviesController, 'destroy'])
      .where('id', router.matchers.number())

    router.post('/events', [AdminEventsController, 'store'])
    router
      .put('/events/:id', [AdminEventsController, 'update'])
      .where('id', router.matchers.number())
    router
      .delete('/events/:id', [AdminEventsController, 'destroy'])
      .where('id', router.matchers.number())

    router.post('/showtimes', [AdminShowtimesController, 'store'])
    router
      .put('/showtimes/:id', [AdminShowtimesController, 'update'])
      .where('id', router.matchers.number())
    router
      .delete('/showtimes/:id', [AdminShowtimesController, 'destroy'])
      .where('id', router.matchers.number())

    router.get('/rooms', [AdminRoomsController, 'index'])
    router.post('/rooms', [AdminRoomsController, 'store'])
    router.put('/rooms/:id', [AdminRoomsController, 'update']).where('id', router.matchers.number())
    router
      .delete('/rooms/:id', [AdminRoomsController, 'destroy'])
      .where('id', router.matchers.number())

    router.post('/cinemas', [AdminCinemasController, 'store'])

    router.post('/tickets/validate', [AdminTicketsController, 'validate'])
    router.get('/tickets/scans', [AdminTicketsController, 'scans'])
  })
  .prefix('/admin')
  .use([middleware.auth(), middleware.admin()])
