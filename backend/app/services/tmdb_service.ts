import env from '#start/env'
import AppException from '#exceptions/app_exception'
import type { Classification } from '#models/movie'

const BASE = 'https://api.themoviedb.org/3'
export const TMDB_IMG = 'https://image.tmdb.org/t/p'

export type TmdbListItem = { id: number; title: string; release_date: string; popularity: number }

export type TmdbMovie = {
  tmdbId: number
  title: string
  originalTitle: string | null
  tagline: string | null
  synopsis: string
  durationMinutes: number
  releaseDate: string
  classification: Classification
  posterUrl: string | null
  backdropUrl: string | null
  trailerUrl: string | null
  popularity: number
  tmdbVote: number
  tmdbVotes: number
  director: string | null
  cast: { name: string; character: string | null; profileUrl: string | null }[]
  genreIds: number[]
}

/** Clasificación de EE. UU. → equivalente mexicano cuando TMDB no trae la de MX. */
const US_TO_MX: Record<string, Classification> = {
  'G': 'AA',
  'PG': 'A',
  'PG-13': 'B',
  'R': 'B15',
  'NC-17': 'C',
}
const MX_VALID = new Set(['AA', 'A', 'B', 'B15', 'C', 'D'])

/**
 * Cliente de The Movie Database (https://developer.themoviedb.org).
 * Acepta la API Key (v3) o el API Read Access Token (v4) en TMDB_API_KEY;
 * la clave vive solo en el backend y Flutter nunca la recibe.
 */
export default class TmdbService {
  /** Se puede reemplazar en las pruebas para no salir a internet. */
  static fetcher: typeof fetch = (...args) => fetch(...args)

  /** Solo para pruebas: fuerza una clave sin tocar el .env. */
  static keyOverride: string | null = null

  static get key() {
    return this.keyOverride ?? env.get('TMDB_API_KEY') ?? ''
  }
  static get enabled() {
    return this.key.length > 0
  }
  static get language() {
    return env.get('TMDB_LANGUAGE') ?? 'es-MX'
  }
  static get region() {
    return env.get('TMDB_REGION') ?? 'MX'
  }

  static async get<T = any>(path: string, query: Record<string, string | number> = {}): Promise<T> {
    if (!this.enabled) {
      throw new AppException(
        'La integración con TMDB no está configurada (TMDB_API_KEY).',
        503,
        'TMDB_DISABLED'
      )
    }
    const isBearer = this.key.startsWith('eyJ')
    const url = new URL(BASE + path)
    for (const [k, v] of Object.entries(query)) url.searchParams.set(k, String(v))
    if (!isBearer) url.searchParams.set('api_key', this.key)
    const headers: Record<string, string> = { accept: 'application/json' }
    if (isBearer) headers.authorization = `Bearer ${this.key}`

    for (let attempt = 0; attempt < 3; attempt++) {
      const res = await this.fetcher(url, { headers, signal: AbortSignal.timeout(10000) })
      if (res.status === 429) {
        await new Promise((r) => setTimeout(r, 1000 * (attempt + 1)))
        continue
      }
      if (res.status === 401)
        throw new AppException('TMDB rechazó la clave configurada.', 502, 'TMDB_UNAUTHORIZED')
      if (res.status === 404) throw AppException.notFound('Película de TMDB')
      if (!res.ok) throw new AppException(`TMDB respondió ${res.status}.`, 502, 'TMDB_ERROR')
      return (await res.json()) as T
    }
    throw new AppException('TMDB limitó las peticiones; intenta más tarde.', 503, 'TMDB_RATE_LIMIT')
  }

  static img(path: string | null | undefined, size: 'w185' | 'w500' | 'w780' | 'w1280') {
    return path ? `${TMDB_IMG}/${size}${path}` : null
  }

  static async genres() {
    const res = await this.get<{ genres: { id: number; name: string }[] }>('/genre/movie/list', {
      language: this.language,
    })
    return res.genres
  }

  static async list(kind: 'now_playing' | 'upcoming', page = 1) {
    const res = await this.get<{ results: TmdbListItem[]; total_pages: number }>(`/movie/${kind}`, {
      language: this.language,
      region: this.region,
      page,
    })
    return res
  }

  static async search(query: string, page = 1) {
    return this.get<{ results: TmdbListItem[]; total_results: number }>('/search/movie', {
      query,
      language: this.language,
      region: this.region,
      include_adult: 'false',
      page,
    })
  }

  /** Detalle completo: duración, tráiler, clasificación mexicana, director y reparto. */
  static async movie(tmdbId: number): Promise<TmdbMovie> {
    const m = await this.get<any>(`/movie/${tmdbId}`, {
      language: this.language,
      append_to_response: 'videos,release_dates,credits',
      include_video_language: `${this.language.split('-')[0]},en,null`,
    })
    return this.mapMovie(m)
  }

  static mapMovie(m: any): TmdbMovie {
    const releases: any[] = m.release_dates?.results ?? []
    const regional = releases.find((r) => r.iso_3166_1 === this.region)?.release_dates ?? []
    const us = releases.find((r) => r.iso_3166_1 === 'US')?.release_dates ?? []
    // Fecha de estreno en cines del país (tipo 3) si existe; si no, la general.
    const theatrical =
      regional.find((d: any) => d.type === 3) ?? regional.find((d: any) => d.type === 2)
    const releaseDate =
      theatrical?.release_date?.slice(0, 10) ||
      m.release_date ||
      new Date().toISOString().slice(0, 10)

    const mxCert = regional
      .map((d: any) =>
        String(d.certification || '')
          .toUpperCase()
          .replace(/\s/g, '')
      )
      .find((c: string) => MX_VALID.has(c))
    const usCert = us.map((d: any) => d.certification).find((c: string) => US_TO_MX[c])
    const classification: Classification =
      (mxCert as Classification) ?? (usCert ? US_TO_MX[usCert] : 'B')

    const videos: any[] = (m.videos?.results ?? []).filter((v: any) => v.site === 'YouTube')
    const lang = this.language.split('-')[0]
    const trailer =
      videos.find((v) => v.type === 'Trailer' && v.iso_639_1 === lang) ??
      videos.find((v) => v.type === 'Trailer') ??
      videos.find((v) => v.type === 'Teaser')

    const director = (m.credits?.crew ?? []).find((c: any) => c.job === 'Director')?.name ?? null
    const cast = (m.credits?.cast ?? []).slice(0, 10).map((c: any) => ({
      name: c.name as string,
      character: (c.character as string) || null,
      profileUrl: this.img(c.profile_path, 'w185'),
    }))

    return {
      tmdbId: m.id,
      title: m.title,
      originalTitle: m.original_title && m.original_title !== m.title ? m.original_title : null,
      tagline: m.tagline || null,
      synopsis: m.overview?.trim() || 'Sinopsis no disponible.',
      durationMinutes: m.runtime || 100,
      releaseDate,
      classification,
      posterUrl: this.img(m.poster_path, 'w500'),
      backdropUrl: this.img(m.backdrop_path, 'w1280'),
      trailerUrl: trailer ? `https://www.youtube.com/watch?v=${trailer.key}` : null,
      popularity: Math.round(Number(m.popularity ?? 0) * 100) / 100,
      tmdbVote: Math.round(Number(m.vote_average ?? 0) * 10) / 10,
      tmdbVotes: Number(m.vote_count ?? 0),
      director,
      cast,
      genreIds: (m.genres ?? []).map((g: any) => g.id as number),
    }
  }
}
