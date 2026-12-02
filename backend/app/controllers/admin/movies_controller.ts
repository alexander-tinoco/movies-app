import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import Movie from '#models/movie'
import AppException from '#exceptions/app_exception'
import { createMovieValidator, tmdbImportValidator, updateMovieValidator } from '#validators/movie'
import NotificationService from '#services/notification_service'
import TmdbService from '#services/tmdb_service'
import TmdbSyncService from '#services/tmdb_sync_service'

async function validGenreIds(ids: number[]) {
  const rows = await db.from('genres').whereIn('id', ids).select('id')
  if (rows.length !== ids.length)
    throw AppException.unprocessable('Algún género no existe.', 'INVALID_GENRE')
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

  /** POST /admin/movies/import-tmdb — importa (o actualiza) una película por su id de TMDB. */
  async importTmdb({ request, response }: HttpContext) {
    const { tmdbId } = await request.validateUsing(tmdbImportValidator)
    const { isNew, movie } = await TmdbSyncService.importOne(tmdbId)
    await movie.load('genres')
    return response.status(isNew ? 201 : 200).send({ data: movie, created: isNew })
  }

  /** GET /admin/tmdb/search?q= — busca en TMDB para elegir qué importar. */
  async searchTmdb({ request }: HttpContext) {
    const q = String(request.input('q', '')).trim()
    if (q.length < 2)
      throw AppException.unprocessable('Escribe al menos 2 caracteres.', 'VALIDATION_ERROR')
    const res = await TmdbService.search(q)
    const imported = new Set(
      (
        await Movie.query()
          .whereIn(
            'tmdb_id',
            res.results.map((r) => r.id)
          )
          .select('tmdb_id')
      ).map((m) => m.tmdbId)
    )
    return {
      data: res.results.slice(0, 20).map((r: any) => ({
        tmdbId: r.id,
        title: r.title,
        releaseDate: r.release_date || null,
        posterUrl: TmdbService.img(r.poster_path, 'w185'),
        imported: imported.has(r.id),
      })),
    }
  }

  /** POST /admin/tmdb/sync — sincroniza cartelera y estrenos con TMDB. */
  async syncTmdb({ request }: HttpContext) {
    const pages = Math.min(Math.max(Number(request.input('pages', 2)) || 2, 1), 5)
    return { data: await TmdbSyncService.run({ pages, notify: true }) }
  }
}
