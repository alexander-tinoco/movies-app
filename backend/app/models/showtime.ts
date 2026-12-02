import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column, hasMany } from '@adonisjs/lucid/orm'
import type { BelongsTo, HasMany } from '@adonisjs/lucid/types/relations'
import Movie from '#models/movie'
import Room from '#models/room'
import ReservationSeat from '#models/reservation_seat'

export default class Showtime extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare movieId: number

  @column()
  declare roomId: number

  @column.dateTime()
  declare startsAt: DateTime

  @column()
  declare language: 'dub' | 'sub'

  @column({ consume: Number })
  declare price: number

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @belongsTo(() => Movie)
  declare movie: BelongsTo<typeof Movie>

  @belongsTo(() => Room)
  declare room: BelongsTo<typeof Room>

  @hasMany(() => ReservationSeat)
  declare reservedSeats: HasMany<typeof ReservationSeat>
}
