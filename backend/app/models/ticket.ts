import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Reservation from '#models/reservation'

export type TicketStatus = 'active' | 'used' | 'void'

export default class Ticket extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare reservationId: number

  @column({ serializeAs: null })
  declare nonce: string

  @column()
  declare status: TicketStatus

  @column.dateTime()
  declare usedAt: DateTime | null

  @column()
  declare usedBy: number | null

  @column()
  declare usedGate: string | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @belongsTo(() => Reservation)
  declare reservation: BelongsTo<typeof Reservation>
}
