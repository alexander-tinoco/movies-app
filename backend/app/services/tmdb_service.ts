import env from '#start/env'
import AppException from '#exceptions/app_exception'

const BASE = 'https://api.themoviedb.org/3'
const IMG = 'https://image.tmdb.org/t/p'

/**
 * Integración opcional con TMDB. La llave vive solo en el .env del backend;
 * Flutter nunca la ve. Sin llave, la importación responde 503.
 */
export default class TmdbService {
  static get enabled() {
    return Boolean(env.get('TMDB_API_KEY'))
  }

  static async movie(tmdbId: number) {
    if (!this.enabled) {
      throw new AppException('La integración con TMDB no está configurada.', 503, 'TMDB_DISABLED')
    }
    const url = `${BASE}/movie/${tmdbId}?language=es-MX&append_to_response=videos,release_dates&api_key=${env.get('TMDB_API_KEY')}`
    const res = await fetch(url, { signal: AbortSignal.timeout(8000) })
    if (res.status === 404) throw AppException.notFound('Película de TMDB')
    if (!res.ok) throw new AppException('TMDB no respondió.', 502, 'TMDB_ERROR')
    const m = (await res.json()) as any
    const trailer = (m.videos?.results ?? []).find((v: any) => v.site === 'YouTube' && v.type === 'Trailer')
    return {
      tmdbId: m.id as number,
      title: m.title as string,
      synopsis: (m.overview as string) || 'Sin sinopsis.',
      durationMinutes: (m.runtime as number) || 90,
      releaseDate: m.release_date as string,
      posterUrl: m.poster_path ? `${IMG}/w500${m.poster_path}` : null,
      backdropUrl: m.backdrop_path ? `${IMG}/w1280${m.backdrop_path}` : null,
      trailerUrl: trailer ? `https://www.youtube.com/watch?v=${trailer.key}` : null,
      popularity: Number(m.popularity ?? 0),
      genreNames: (m.genres ?? []).map((g: any) => g.name as string),
    }
  }
}
