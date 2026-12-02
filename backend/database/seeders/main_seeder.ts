import { BaseSeeder } from '@adonisjs/lucid/seeders'
import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import User from '#models/user'
import UserPreference from '#models/user_preference'
import Genre from '#models/genre'
import Cinema from '#models/cinema'
import Room from '#models/room'
import Movie from '#models/movie'
import Event from '#models/event'
import Showtime from '#models/showtime'
import Review from '#models/review'
import Favorite from '#models/favorite'
import Notification from '#models/notification'
import ReservationService from '#services/reservation_service'
import { recomputeRating } from '#services/rating_service'
import ScheduleService from '#services/schedule_service'
import TmdbService from '#services/tmdb_service'
import TmdbSyncService from '#services/tmdb_sync_service'

/**
 * Datos de demostración de Prism. Con TMDB_API_KEY el catálogo (cartelera,
 * estrenos, pósters, tráilers y reparto) viene de TMDB; sin clave se usan
 * películas ficticias. Cines, salas, personas y reservas son simulados. Contraseñas de prueba documentadas en el README:
 *   admin@prism.test / Admin1234   ·   demo@prism.test / Demo1234
 */
export default class MainSeeder extends BaseSeeder {
  static environment = ['development', 'test']

  async run() {
    const ZONE = 'America/Mexico_City'
    const today = DateTime.now().setZone(ZONE).startOf('day')

    // Géneros
    const genreNames = [
      'Acción',
      'Animación',
      'Ciencia ficción',
      'Comedia',
      'Documental',
      'Drama',
      'Fantasía',
      'Romance',
      'Suspenso',
      'Terror',
    ]
    const slug = (s: string) =>
      s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/\s+/g, '-')
    const genres = await Genre.createMany(genreNames.map((name) => ({ name, slug: slug(name) })))
    const G = Object.fromEntries(genres.map((g) => [g.name, g.id]))

    // Usuarios
    const admin = await User.create({
      fullName: 'Administración Prism',
      email: 'admin@prism.test',
      password: 'Admin1234',
      role: 'admin',
    })
    const demo = await User.create({
      fullName: 'Alex Rivera',
      email: 'demo@prism.test',
      password: 'Demo1234',
      role: 'user',
    })
    const others = await User.createMany([
      { fullName: 'Ana Torres', email: 'ana@prism.test', password: 'Demo1234', role: 'user' },
      { fullName: 'Luis Campos', email: 'luis@prism.test', password: 'Demo1234', role: 'user' },
      { fullName: 'Sofía Méndez', email: 'sofia@prism.test', password: 'Demo1234', role: 'user' },
      { fullName: 'Diego Salas', email: 'diego@prism.test', password: 'Demo1234', role: 'user' },
    ])

    // Cines (ubicaciones simuladas en Durango, Dgo.)
    const [centro, paseo, norte] = await Cinema.createMany([
      {
        name: 'Prism Centro',
        address: 'Av. 20 de Noviembre 410, Zona Centro',
        city: 'Durango',
        latitude: 24.024,
        longitude: -104.6696,
      },
      {
        name: 'Prism Paseo',
        address: 'Blvd. Felipe Pescador 1800',
        city: 'Durango',
        latitude: 24.0332,
        longitude: -104.6467,
      },
      {
        name: 'Prism Norte',
        address: 'Av. Universidad 205',
        city: 'Durango',
        latitude: 24.0451,
        longitude: -104.6612,
      },
    ])
    for (const u of [admin, demo, ...others]) {
      await UserPreference.create({
        userId: u.id,
        preferredCinemaId: u.id === demo.id ? centro.id : null,
      })
    }
    await demo.related('favoriteGenres').attach([G['Ciencia ficción'], G['Drama'], G['Suspenso']])

    const ROWS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    const roomSpecs: Array<[Cinema, string, Room['format'], number, number]> = [
      [centro, 'Sala 1', 'IMAX', 10, 16],
      [centro, 'Sala 2', '2D', 8, 12],
      [centro, 'Sala 3', 'VIP', 6, 8],
      [paseo, 'Sala 1', '3D', 8, 14],
      [paseo, 'Sala 2', '2D', 8, 12],
      [norte, 'Sala 1', '4DX', 7, 10],
      [norte, 'Sala 2', '2D', 8, 12],
    ]
    const rooms: Room[] = []
    for (const [cinema, name, format, rowsCount, seatsPerRow] of roomSpecs) {
      const room = await Room.create({ cinemaId: cinema.id, name, format, rowsCount, seatsPerRow })
      const seats = []
      for (let i = 0; i < rowsCount; i++) {
        for (let n = 1; n <= seatsPerRow; n++) {
          // Fila A, asientos 1 y 2: espacio para silla de ruedas
          const type = i === 0 && n <= 2 ? 'accessible' : format === 'VIP' ? 'vip' : 'standard'
          seats.push({ room_id: room.id, row_label: ROWS[i], number: n, type })
        }
      }
      await db.table('seats').multiInsert(seats)
      rooms.push(room)
    }

    // Catálogo: TMDB si hay clave; si no, películas ficticias de respaldo.
    if (TmdbService.enabled && process.env.NODE_ENV !== 'test') {
      await TmdbSyncService.run({ pages: 2, notify: false, schedule: false })
    } else {
      await this.fictionalCatalog(today, G)
    }
    await ScheduleService.fill(7)

    const showing = await Movie.query().where('status', 'now_showing').orderBy('popularity', 'desc')
    const upcoming = await Movie.query().where('status', 'upcoming').orderBy('release_date', 'asc')
    const showtimes = await Showtime.query()
      .where('starts_at', '>', DateTime.utc().toSQL({ includeOffset: false })!)
      .orderBy('starts_at')

    // Eventos
    const at = (days: number, hour: number) => today.plus({ days }).set({ hour }).toUTC()
    await Event.createMany([
      {
        title: 'Festival de Cine Independiente',
        type: 'festival',
        description:
          'Tres días de cortometrajes y óperas primas de realizadores locales, con charlas al final de cada bloque.',
        cinemaId: centro.id,
        startsAt: at(5, 16),
        endsAt: at(7, 23),
        artPalette: 'marea',
        capacity: 300,
      },
      {
        title: `Preestreno: ${upcoming[0]?.title ?? 'función sorpresa'}`,
        type: 'premiere',
        description:
          'Función anticipada antes del estreno. Cupo limitado para quienes tengan cuenta Prism.',
        cinemaId: paseo.id,
        movieId: upcoming[0]?.id ?? null,
        startsAt: at(8, 20),
        endsAt: at(8, 23),
        artPalette: 'bruma',
        capacity: 120,
      },
      {
        title: `Maratón ${showing[0].title}`,
        type: 'marathon',
        description:
          'Proyección doble con versión extendida y documental del rodaje. Incluye palomitas al medio tiempo.',
        cinemaId: norte.id,
        movieId: showing[0].id,
        startsAt: at(12, 17),
        endsAt: at(12, 23),
        artPalette: 'orbita',
        capacity: 70,
      },
      {
        title: 'Función relajada',
        type: 'special',
        description:
          'Luces tenues, volumen moderado y libertad para moverse. Pensada para personas con sensibilidad sensorial y familias.',
        cinemaId: centro.id,
        movieId: showing[Math.min(3, showing.length - 1)].id,
        startsAt: at(3, 11),
        endsAt: at(3, 13),
        artPalette: 'lumbre',
        capacity: 48,
      },
    ])

    // Reseñas (1–5 estrellas)
    const comments: Array<[number, number, string]> = [
      [0, 5, 'Visualmente impresionante y con un final que se queda contigo varios días.'],
      [0, 4, 'Muy buena, aunque el segundo acto se siente un poco largo.'],
      [1, 4, 'Actuaciones sinceras; la fotografía del mar es lo mejor.'],
      [2, 4, 'Atmósfera increíble, la música de sintetizador es un acierto.'],
      [2, 3, 'Interesante idea, pero esperaba más del giro final.'],
      [3, 5, 'Ideal para ir con niños, y los adultos también la disfrutan.'],
      [4, 4, 'Persecuciones muy bien filmadas, sin abusar de los efectos.'],
      [5, 4, 'Tensa de principio a fin, aunque no apta para todo público.'],
    ]
    for (const [i, [movieIdx, rating, comment]] of comments.entries()) {
      await Review.create({
        userId: others[i % others.length].id,
        movieId: showing[movieIdx % showing.length].id,
        rating,
        comment,
      })
    }
    for (const mv of showing) await recomputeRating(mv.id)

    // Favoritos y una reserva de ejemplo con su boleto (PLUS 02)
    await Favorite.createMany([
      { userId: demo.id, movieId: showing[0].id },
      { userId: demo.id, movieId: showing[Math.min(2, showing.length - 1)].id },
      ...(upcoming[0] ? [{ userId: demo.id, movieId: upcoming[0].id }] : []),
    ])
    const tomorrowShow = showtimes.find(
      (s) => s.movieId === showing[0].id && s.startsAt > DateTime.utc().plus({ hours: 20 })
    )!
    const seatRows = await db
      .from('seats')
      .where('room_id', tomorrowShow.roomId)
      .where('row_label', 'F')
      .whereIn('number', [7, 8])
      .select('id')
    await ReservationService.create(
      demo.id,
      tomorrowShow.id,
      seatRows.map((s) => s.id)
    )

    // Ocupación simulada en algunas funciones de hoy y mañana
    for (const s of showtimes
      .filter((x) => x.startsAt > DateTime.utc() && x.startsAt < DateTime.utc().plus({ days: 2 }))
      .slice(0, 12)) {
      const free = await db
        .from('seats')
        .where('room_id', s.roomId)
        .whereNotIn('id', db.from('reservation_seats').where('showtime_id', s.id).select('seat_id'))
        .where('type', '!=', 'accessible')
        .orderByRaw('RAND()')
        .limit(4)
        .select('id')
      if (free.length)
        await ReservationService.create(
          others[s.id % others.length].id,
          s.id,
          free.map((f) => f.id)
        )
    }

    // Notificaciones de bienvenida y de estreno
    await Notification.createMany([
      {
        userId: demo.id,
        type: 'system',
        title: 'Bienvenido a Prism',
        body: 'Guarda tus películas favoritas y recibe avisos de estrenos y eventos.',
        data: null,
      },
      {
        userId: demo.id,
        type: 'release',
        title: 'Próximo estreno',
        body: upcoming[0]
          ? `${upcoming[0].title} llega a Prism el ${upcoming[0].releaseDate.setLocale('es').toFormat("d 'de' LLLL")}.`
          : 'Pronto anunciaremos nuevos estrenos.',
        data: upcoming[0] ? { movieId: upcoming[0].id } : null,
      },
      {
        userId: demo.id,
        type: 'event',
        title: 'Nuevo evento',
        body: `Preestreno de ${upcoming[0]?.title ?? 'una película sorpresa'} en Prism Paseo. Cupo limitado.`,
        data: { eventId: 2 },
      },
    ])
  }

  /** Catálogo ficticio de respaldo (sin clave de TMDB y en las pruebas). */
  private async fictionalCatalog(today: DateTime, G: Record<string, number>) {
    // Películas ficticias (arte en degradado generado en la app a partir de art_palette)
    const m = (
      title: string,
      palette: string,
      classification: Movie['classification'],
      duration: number,
      genreList: string[],
      status: Movie['status'],
      releaseOffset: number,
      popularity: number,
      synopsis: string,
      trailerUrl: string | null = null
    ) => ({
      title,
      palette,
      classification,
      duration,
      genreList,
      status,
      releaseOffset,
      popularity,
      synopsis,
      trailerUrl,
    })

    const catalog = [
      m(
        'Órbita',
        'orbita',
        'A',
        131,
        ['Ciencia ficción', 'Drama'],
        'now_showing',
        -12,
        98,
        'Una ingeniera de comunicaciones queda sola en una estación que pierde contacto con la Tierra y debe decidir si seguir una señal que nadie más escucha.'
      ),
      m(
        'Marea Alta',
        'marea',
        'B',
        124,
        ['Drama'],
        'now_showing',
        -20,
        84,
        'En un pueblo costero que se hunde poco a poco, tres hermanos vuelven a la casa familiar para decidir qué salvar antes de la última marea del año.'
      ),
      m(
        'Neón 1999',
        'neon',
        'B15',
        112,
        ['Ciencia ficción', 'Suspenso'],
        'now_showing',
        -6,
        91,
        'La víspera del año 2000, un programador descubre que el apagón que todos temen ya ocurrió y que la ciudad entera vive dentro de una copia.'
      ),
      m(
        'Lumbre',
        'lumbre',
        'AA',
        98,
        ['Animación', 'Fantasía'],
        'now_showing',
        -27,
        77,
        'Una pequeña chispa escapa de una fogata y recorre el bosque en invierno buscando un lugar donde pueda brillar sin quemar nada.'
      ),
      m(
        'Kilómetro Cero',
        'km',
        'B15',
        119,
        ['Acción'],
        'now_showing',
        -3,
        88,
        'Una conductora de rally clandestino acepta una última carrera de costa a costa sin saber que el premio es la prueba de un crimen.'
      ),
      m(
        'Sal y Ceniza',
        'sal',
        'C',
        140,
        ['Suspenso', 'Drama'],
        'now_showing',
        -15,
        69,
        'Una periodista investiga la desaparición de un salinero y encuentra un pueblo entero que prefiere olvidar lo que pasó hace treinta años.'
      ),
      m(
        'Bruma',
        'bruma',
        'C',
        101,
        ['Terror'],
        'upcoming',
        9,
        73,
        'Cuando la niebla cubre un valle durante siete días seguidos, los vecinos empiezan a oír voces conocidas pidiendo que abran la puerta.',
        'https://www.youtube.com/watch?v=R6MlUcmOul8'
      ),
      m(
        'Jardín de Invierno',
        'jardin',
        'A',
        107,
        ['Romance', 'Drama'],
        'upcoming',
        23,
        66,
        'Dos botánicos rivales comparten por error el mismo invernadero durante una temporada y deben cuidar juntos una flor que solo abre una vez cada diez años.',
        'https://www.youtube.com/watch?v=eRsGyueVLvQ'
      ),
    ]

    const movies: Movie[] = []
    for (const c of catalog) {
      const movie = await Movie.create({
        title: c.title,
        synopsis: c.synopsis,
        classification: c.classification,
        durationMinutes: c.duration,
        releaseDate: today.plus({ days: c.releaseOffset }),
        artPalette: c.palette,
        popularity: c.popularity,
        trailerUrl: c.trailerUrl ?? 'https://www.youtube.com/watch?v=aqz-KE-bpKQ',
        status: c.status,
      })
      await movie.related('genres').attach(c.genreList.map((g) => G[g]))
      movies.push(movie)
    }
  }
}
