import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import Movie from '#models/movie'
import Genre from '#models/genre'
import AppException from '#exceptions/app_exception'
import { createMovieValidator, tmdbImportValidator, updateMovieValidator } from '#validators/movie'
import NotificationService from '#services/notification_service'
import TmdbService from '#services/tmdb_service'

async function validGenreIds(ids: number[]) {
  const rows = await db.from('genres').whereIn('id', ids).select('id')
  if (rows.length !== ids.length) throw AppException.unprocessable('Algún género no existe.', 'INVALID_GENRE')
  return ids
}

export default class AdminMoviesController {
  /** GET /admin/movies — incluye archivadas. */
  async index({ request }: HttpContext) {
    const q = Movie.query().preload('genres').orderBy('updated_at', 'desc')
    const status = request.input('status')
    if (status) q.where('status', status)
    return q.paginate(Number(request.input('page', 1)) || 1, 50)
  }

  /** POST /admin/movies — si es un próximo estreno, avisa a quien lo pidió. */
  async store({ request, response }: HttpContext) {
    const { genreIds, releaseDate, ...data } = await request.validateUsing(createMovieValidator)
    await validGenreIds(genreIds)
    const movie = await db.transaction(async (trx) => {
      const m = await Movie.create(
        { ...data, releaseDate: DateTime.fromJSDate(releaseDate) },
        { client: trx }
      )
      await m.related('genres').attach(genreIds, trx)
      return m
    })
    if (movie.status === 'upcoming') {
      await NotificationService.broadcast(
        'release',
        'Nuevo estreno',
        `${movie.title} llega el ${movie.releaseDate.setLocale('es').toFormat("d 'de' LLLL")}.`,
        { movieId: movie.id }
      )
    }
    await movie.load('genres')
    return response.created({ data: movie })
  }

  /** PUT /admin/movies/:id */
  async update({ params, request }: HttpContext) {
    const movie = await Movie.findOrFail(params.id)
    const { genreIds, releaseDate, ...data } = await request.validateUsing(updateMovieValidator)
    if (genreIds) await validGenreIds(genreIds)
    await db.transaction(async (trx) => {
      movie.useTransaction(trx)
      movie.merge(data)
      if (releaseDate) movie.releaseDate = DateTime.fromJSDate(releaseDate)
      await movie.save()
      if (genreIds) await movie.related('genres').sync(genreIds, true, trx)
    })
    await movie.load('genres')
    return { data: movie }
  }

  /** DELETE /admin/movies/:id — si tiene reservas se archiva en vez de borrarse. */
  async destroy({ params, response }: HttpContext) {
    const movie = await Movie.findOrFail(params.id)
    const hasBookings = await db
      .from('reservations')
      .join('showtimes', 'showtimes.id', 'reservations.showtime_id')
      .where('showtimes.movie_id', movie.id)
      .first()
    if (hasBookings) {
      movie.status = 'archived'
      await movie.save()
      return { data: movie, archived: true }
    }
    await movie.delete()
    return response.noContent()
  }

  /** POST /admin/movies/import-tmdb — importa una película desde TMDB (opcional). */
  async importTmdb({ request, response }: HttpContext) {
    const { tmdbId } = await request.validateUsing(tmdbImportValidator)
    if (await Movie.findBy('tmdb_id', tmdbId)) {
      throw AppException.conflict('Esa película ya fue importada.', 'ALREADY_IMPORTED')
    }
    const t = await TmdbService.movie(tmdbId)
    const release = DateTime.fromISO(t.releaseDate)
    const genres = await Genre.query().whereIn('name', t.genreNames)
    const movie = await Movie.create({
      tmdbId: t.tmdbId,
      title: t.title,
      synopsis: t.synopsis,
      classification: 'B',
      durationMinutes: t.durationMinutes,
      releaseDate: release,
      posterUrl: t.posterUrl,
      backdropUrl: t.backdropUrl,
      trailerUrl: t.trailerUrl,
      popularity: t.popularity,
      status: release > DateTime.now() ? 'upcoming' : 'now_showing',
    })
    if (genres.length) await movie.related('genres').attach(genres.map((g) => g.id))
    await movie.load('genres')
    return response.created({ data: movie })
  }
}
