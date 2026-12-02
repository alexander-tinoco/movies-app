import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Seat from '#models/seat'

export default class ReservationSeat extends BaseModel {
  static table = 'reservation_seats'

  @column({ isPrimary: true })
  declare id: number

  @column()
  declare reservationId: number

  @column()
  declare showtimeId: number

  @column()
  declare seatId: number

  @column({ consume: Number })
  declare price: number

  @belongsTo(() => Seat)
  declare seat: BelongsTo<typeof Seat>
}
