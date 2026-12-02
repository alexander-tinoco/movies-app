import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column, hasMany } from '@adonisjs/lucid/orm'
import type { BelongsTo, HasMany } from '@adonisjs/lucid/types/relations'
import Cinema from '#models/cinema'
import Seat from '#models/seat'

export type RoomFormat = '2D' | '3D' | 'IMAX' | 'VIP' | '4DX'

export default class Room extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare cinemaId: number

  @column()
  declare name: string

  @column()
  declare format: RoomFormat

  @column()
  declare rowsCount: number

  @column()
  declare seatsPerRow: number

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @belongsTo(() => Cinema)
  declare cinema: BelongsTo<typeof Cinema>

  @hasMany(() => Seat)
  declare seats: HasMany<typeof Seat>
}
