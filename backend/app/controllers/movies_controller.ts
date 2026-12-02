import type { HttpContext } from '@adonisjs/core/http'
import type { ModelQueryBuilderContract } from '@adonisjs/lucid/types/model'
import { DateTime } from 'luxon'
import Movie from '#models/movie'
import Review from '#models/review'
import Favorite from '#models/favorite'
import { movieListValidator, movieSearchValidator } from '#validators/movie'

type Filters = { genre?: string; year?: number; sort?: string }

function applyFilters(q: ModelQueryBuilderContract<typeof Movie>, f: Filters) {
  if (f.genre) {
    const g = f.genre
    q.whereHas('genres', (gq) => {
      if (/^\d+$/.test(g)) gq.where('genres.id', Number(g))
      else gq.where('genres.slug', g)
    })
  }
  if (f.year) q.whereRaw('YEAR(release_date) = ?', [f.year])
  switch (f.sort) {
    case 'release':
      q.orderBy('release_date', 'desc')
      break
    case 'rating':
      q.orderBy('rating_avg', 'desc')
      break
    case 'title':
      q.orderBy('title', 'asc')
      break
    default:
      q.orderBy('popularity', 'desc')
  }
  q.orderBy('id', 'asc')
  return q.preload('genres', (gq) => gq.orderBy('name'))
}

export default class MoviesController {
  /** GET /movies — catálogo con filtros (género, año, estado, orden) y paginación. */
  async index({ request }: HttpContext) {
    const f = await request.validateUsing(movieListValidator, { data: request.qs() })
    const q = Movie.query()
    if (f.status) q.where('status', f.status)
    else q.whereNot('status', 'archived')
    return applyFilters(q, f).paginate(f.page ?? 1, f.perPage ?? 20)
  }

  /** GET /movies/now-showing — cartelera actual. */
  async nowShowing({ request }: HttpContext) {
    const f = await request.validateUsing(movieListValidator, { data: request.qs() })
    return applyFilters(Movie.query().where('status', 'now_showing'), f).paginate(
      f.page ?? 1,
      f.perPage ?? 20
    )
  }

  /** GET /movies/upcoming — próximos estrenos con días restantes para la cuenta regresiva. */
  async upcoming({ request }: HttpContext) {
    const f = await request.validateUsing(movieListValidator, { data: request.qs() })
    const q = Movie.query().where('status', 'upcoming')
    applyFilters(q, f)
    q.clearOrder().orderBy('release_date', 'asc').orderBy('id', 'asc')
    const page = await q.paginate(f.page ?? 1, f.perPage ?? 20)
    const today = DateTime.now().setZone('America/Mexico_City').startOf('day')
    const json = page.serialize()
    json.data = json.data.map((m: any) => ({
      ...m,
      daysUntilRelease: Math.max(
        0,
        Math.ceil(
          DateTime.fromISO(m.releaseDate, { zone: 'America/Mexico_City' }).diff(today, 'days').days
        )
      ),
    }))
    return json
  }

  /** GET /movies/search?q= — búsqueda por título, combinable con año y género. */
  async search({ request }: HttpContext) {
    const f = await request.validateUsing(movieSearchValidator, { data: request.qs() })
    const term = f.q.replace(/[\\%_]/g, (c) => `\\${c}`)
    const q = Movie.query().whereNot('status', 'archived').where('title', 'like', `%${term}%`)
    return applyFilters(q, f).paginate(f.page ?? 1, f.perPage ?? 20)
  }

  /** GET /movies/:id — detalle; si hay sesión incluye si es favorita y la reseña propia. */
  async show({ params, auth }: HttpContext) {
    const movie = await Movie.query()
      .where('id', params.id)
      .preload('genres', (gq) => gq.orderBy('name'))
      .firstOrFail()
    const result: Record<string, unknown> = { ...movie.serialize() }
    if (await auth.check()) {
      const userId = auth.user!.id
      result.isFavorite = !!(await Favorite.query().where({ userId, movieId: movie.id }).first())
      result.myReview = await Review.query().where({ userId, movieId: movie.id }).first()
    }
    return { data: result }
  }

  /** GET /movies/:id/reviews */
  async reviews({ params, request }: HttpContext) {
    await Movie.findOrFail(params.id)
    const page = Number(request.input('page', 1)) || 1
    return Review.query()
      .where('movie_id', params.id)
      .preload('user', (u) => u.select('id', 'full_name'))
      .orderBy('created_at', 'desc')
      .paginate(page, 20)
  }
}
