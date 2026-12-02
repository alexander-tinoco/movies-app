import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Cinema from '#models/cinema'

export default class UserPreference extends BaseModel {
  static table = 'user_preferences'

  @column({ isPrimary: true })
  declare userId: number

  @column()
  declare preferredCinemaId: number | null

  @column({ consume: Boolean })
  declare notifyReleases: boolean

  @column({ consume: Boolean })
  declare notifyEvents: boolean

  @column({ consume: Boolean })
  declare notifyPromotions: boolean

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @belongsTo(() => Cinema, { foreignKey: 'preferredCinemaId' })
  declare preferredCinema: BelongsTo<typeof Cinema>
}
