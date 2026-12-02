import { DateTime } from 'luxon'
import { BaseModel, column } from '@adonisjs/lucid/orm'

export default class TicketScan extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare ticketId: number | null

  @column()
  declare scannedBy: number

  @column()
  declare result: 'valid' | 'already_used' | 'void' | 'invalid'

  @column()
  declare gate: string | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime
}
