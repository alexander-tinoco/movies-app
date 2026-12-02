import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import Genre from '#models/genre'
import Movie from '#models/movie'
import TmdbService, { type TmdbMovie } from '#services/tmdb_service'
import NotificationService from '#services/notification_service'
import ScheduleService, { LOCAL_ZONE } from '#services/schedule_service'

export type SyncSummary = {
  genres: number
  nowShowing: number
  upcoming: number
  created: number
  updated: number
  archived: number
  showtimesCreated: number
  showtimesRemoved: number
}

const slug = (s: string) =>
  s
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '')

/**
 * Sincroniza el catálogo con TMDB:
 * géneros → cartelera (now_playing) → próximos estrenos (upcoming) → detalle
 * de cada película (duración, tráiler, clasificación MX, reparto) → archiva lo
 * que ya no está → programa funciones simuladas para la semana.
 */
export default class TmdbSyncService {
  static async run(
    opts: { pages?: number; notify?: boolean; schedule?: boolean } = {}
  ): Promise<SyncSummary> {
    const pages = opts.pages ?? 2
    const summary: SyncSummary = {
      genres: 0,
      nowShowing: 0,
      upcoming: 0,
      created: 0,
      updated: 0,
      archived: 0,
      showtimesCreated: 0,
      showtimesRemoved: 0,
    }

    // 1. Géneros
    const genreMap = new Map<number, number>()
    for (const g of await TmdbService.genres()) {
      const existing =
        (await Genre.findBy('tmdb_id', g.id)) ??
        (await Genre.findBy('name', g.name)) ??
        (await Genre.findBy('slug', slug(g.name)))
      const genre = existing ?? new Genre()
      genre.merge({ name: g.name, slug: slug(g.name), tmdbId: g.id })
      await genre.save()
      genreMap.set(g.id, genre.id)
      summary.genres++
    }

    // 2. Listas
    const today = DateTime.now().setZone(LOCAL_ZONE).toISODate()!
    const nowIds = new Set<number>()
    const upcomingIds = new Set<number>()
    for (let p = 1; p <= pages; p++) {
      const res = await TmdbService.list('now_playing', p)
      res.results.forEach((m) => nowIds.add(m.id))
      if (p >= res.total_pages) break
    }
    for (let p = 1; p <= pages; p++) {
      const res = await TmdbService.list('upcoming', p)
      res.results.filter((m) => !nowIds.has(m.id)).forEach((m) => upcomingIds.add(m.id))
      if (p >= res.total_pages) break
    }

    // 3. Detalle (de 5 en 5 para respetar el límite de TMDB)
    const ids = [...nowIds, ...upcomingIds]
    const details: TmdbMovie[] = []
    for (let i = 0; i < ids.length; i += 5) {
      const batch = await Promise.all(
        ids.slice(i, i + 5).map((id) => TmdbService.movie(id).catch(() => null))
      )
      details.push(...batch.filter((d): d is TmdbMovie => d !== null))
    }

    const seen = new Set<number>()
    for (const d of details) {
      // La fecha regional decide: si aún no se estrena en MX, va a "próximamente".
      const status =
        d.releaseDate > today ? 'upcoming' : nowIds.has(d.tmdbId) ? 'now_showing' : 'upcoming'
      const { isNew, movie } = await this.upsert(d, status, genreMap)
      seen.add(movie.id)
      if (status === 'now_showing') summary.nowShowing++
      else summary.upcoming++
      if (isNew) {
        summary.created++
        if (opts.notify && status === 'upcoming') {
          await NotificationService.broadcast(
            'release',
            'Nuevo estreno',
            `${movie.title} llega el ${movie.releaseDate.setLocale('es').toFormat("d 'de' LLLL")}.`,
            { movieId: movie.id }
          )
        }
      } else summary.updated++
    }

    // 4. Lo que salió de cartelera se archiva (se conserva por sus reseñas y reservas)
    summary.archived = Number(
      await db
        .from('movies')
        .whereNotNull('tmdb_id')
        .whereNot('status', 'archived')
        .if(seen.size > 0, (q) => q.whereNotIn('id', [...seen]))
        .update({ status: 'archived', updated_at: DateTime.utc().toSQL({ includeOffset: false }) })
    )

    // 5. Funciones simuladas
    if (opts.schedule !== false) {
      summary.showtimesRemoved = await ScheduleService.pruneArchived()
      summary.showtimesCreated = await ScheduleService.fill()
    }
    return summary
  }

  /** Crea o actualiza una película por tmdb_id. Conserva reseñas y calificación Prism. */
  static async upsert(d: TmdbMovie, status: Movie['status'], genreMap: Map<number, number>) {
    let movie = await Movie.findBy('tmdb_id', d.tmdbId)
    const isNew = !movie
    movie = movie ?? new Movie()
    movie.merge({
      tmdbId: d.tmdbId,
      title: d.title.slice(0, 160),
      originalTitle: d.originalTitle?.slice(0, 200) ?? null,
      tagline: d.tagline?.slice(0, 300) ?? null,
      synopsis: d.synopsis,
      classification: d.classification,
      durationMinutes: d.durationMinutes,
      releaseDate: DateTime.fromISO(d.releaseDate),
      posterUrl: d.posterUrl,
      backdropUrl: d.backdropUrl,
      trailerUrl: d.trailerUrl,
      popularity: Math.min(d.popularity, 999999),
      tmdbVote: d.tmdbVote,
      tmdbVotes: d.tmdbVotes,
      director: d.director,
      cast: d.cast,
      status,
      syncedAt: DateTime.utc(),
    })
    await movie.save()
    const genreIds = d.genreIds.map((g) => genreMap.get(g)).filter((g): g is number => !!g)
    await movie.related('genres').sync(genreIds)
    return { isNew, movie }
  }

  /** Importa una sola película por su id de TMDB (panel admin). */
  static async importOne(tmdbId: number) {
    const genres = await Genre.query().whereNotNull('tmdb_id')
    const genreMap = new Map(genres.map((g) => [g.tmdbId!, g.id]))
    const d = await TmdbService.movie(tmdbId)
    const today = DateTime.now().setZone(LOCAL_ZONE).toISODate()!
    return this.upsert(d, d.releaseDate > today ? 'upcoming' : 'now_showing', genreMap)
  }
}
