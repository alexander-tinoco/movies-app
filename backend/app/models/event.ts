import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Cinema from '#models/cinema'
import Movie from '#models/movie'

export type EventType = 'festival' | 'premiere' | 'marathon' | 'special'

export default class Event extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare title: string

  @column()
  declare type: EventType

  @column()
  declare description: string

  @column()
  declare cinemaId: number | null

  @column()
  declare movieId: number | null

  @column.dateTime()
  declare startsAt: DateTime

  @column.dateTime()
  declare endsAt: DateTime | null

  @column()
  declare imageUrl: string | null

  @column()
  declare artPalette: string | null

  @column()
  declare capacity: number | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @belongsTo(() => Cinema)
  declare cinema: BelongsTo<typeof Cinema>

  @belongsTo(() => Movie)
  declare movie: BelongsTo<typeof Movie>
}
