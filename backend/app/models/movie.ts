import { DateTime } from 'luxon'
import { BaseModel, column, hasMany, manyToMany } from '@adonisjs/lucid/orm'
import type { HasMany, ManyToMany } from '@adonisjs/lucid/types/relations'
import Genre from '#models/genre'
import Review from '#models/review'
import Showtime from '#models/showtime'

export type MovieStatus = 'now_showing' | 'upcoming' | 'archived'
export type Classification = 'AA' | 'A' | 'B' | 'B15' | 'C' | 'D'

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
