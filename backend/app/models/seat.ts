import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Room from '#models/room'

export type SeatType = 'standard' | 'accessible' | 'vip'

export default class Seat extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare roomId: number

  @column()
  declare rowLabel: string

  @column()
  declare number: number

  @column()
  declare type: SeatType

  @belongsTo(() => Room)
  declare room: BelongsTo<typeof Room>

  get label() {
    return `${this.rowLabel}${this.number}`
  }
}
