import { DateTime } from 'luxon'
import { BaseModel, column, hasMany, manyToMany } from '@adonisjs/lucid/orm'
import type { HasMany, ManyToMany } from '@adonisjs/lucid/types/relations'
import Genre from '#models/genre'
import Review from '#models/review'
import Showtime from '#models/showtime'

export type MovieStatus = 'now_showing' | 'upcoming' | 'archived'
export type Classification = 'AA' | 'A' | 'B' | 'B15' | 'C' | 'D'

export type CastMember = { name: string; character: string | null; profileUrl: string | null }

export default class Movie extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare tmdbId: number | null

  @column()
  declare title: string

  @column()
  declare synopsis: string

  @column()
  declare classification: Classification

  @column()
  declare durationMinutes: number

  @column.date()
  declare releaseDate: DateTime

  @column()
  declare posterUrl: string | null

  @column()
  declare backdropUrl: string | null

  @column()
  declare trailerUrl: string | null

  @column()
  declare artPalette: string | null

  @column({ consume: Number })
  declare popularity: number

  @column({ consume: Number })
  declare ratingAvg: number

  @column()
  declare ratingsCount: number

  @column()
  declare status: MovieStatus

  @column()
  declare originalTitle: string | null

  @column()
  declare tagline: string | null

  @column()
  declare director: string | null

  /** Reparto principal: [{ name, character, profileUrl }]. */
  @column({
    prepare: (v: unknown) => (v === null || v === undefined ? null : JSON.stringify(v)),
    consume: (v: unknown) => (typeof v === 'string' ? JSON.parse(v) : v),
  })
  declare cast: CastMember[] | null

  /** Calificación pública de TMDB (0–10); la de Prism es ratingAvg (1–5). */
  @column({ consume: Number })
  declare tmdbVote: number

  @column()
  declare tmdbVotes: number

  @column.dateTime()
  declare syncedAt: DateTime | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @manyToMany(() => Genre, { pivotTable: 'movie_genres' })
  declare genres: ManyToMany<typeof Genre>

  @hasMany(() => Review)
  declare reviews: HasMany<typeof Review>

  @hasMany(() => Showtime)
  declare showtimes: HasMany<typeof Showtime>
}
