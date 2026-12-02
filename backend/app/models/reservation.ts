import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column, hasMany, hasOne } from '@adonisjs/lucid/orm'
import type { BelongsTo, HasMany, HasOne } from '@adonisjs/lucid/types/relations'
import ReservationSeat from '#models/reservation_seat'
import Showtime from '#models/showtime'
import Ticket from '#models/ticket'
import User from '#models/user'

export default class Reservation extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare userId: number

  @column()
  declare showtimeId: number

  @column()
  declare code: string

  @column()
  declare status: 'confirmed' | 'cancelled'

  @column()
  declare seatsCount: number

  @column({ consume: Number })
  declare total: number

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @belongsTo(() => User)
  declare user: BelongsTo<typeof User>

  @belongsTo(() => Showtime)
  declare showtime: BelongsTo<typeof Showtime>

  @hasMany(() => ReservationSeat)
  declare seats: HasMany<typeof ReservationSeat>

  @hasOne(() => Ticket)
  declare ticket: HasOne<typeof Ticket>
}
