import { DateTime } from 'luxon'
import hash from '@adonisjs/core/services/hash'
import { compose } from '@adonisjs/core/helpers'
import { BaseModel, column, hasMany, hasOne, manyToMany } from '@adonisjs/lucid/orm'
import type { HasMany, HasOne, ManyToMany } from '@adonisjs/lucid/types/relations'
import { withAuthFinder } from '@adonisjs/auth/mixins/lucid'
import { DbAccessTokensProvider } from '@adonisjs/auth/access_tokens'
import Favorite from '#models/favorite'
import Genre from '#models/genre'
import Reservation from '#models/reservation'
import Review from '#models/review'
import UserPreference from '#models/user_preference'

/** Las contraseñas se guardan con hash scrypt (nunca en texto plano). */
const AuthFinder = withAuthFinder(() => hash.use('scrypt'), {
  uids: ['email'],
  passwordColumnName: 'password',
})

export type UserRole = 'user' | 'admin'

export default class User extends compose(BaseModel, AuthFinder) {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare fullName: string

  @column()
  declare email: string

  @column({ serializeAs: null })
  declare password: string

  @column()
  declare role: UserRole

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @hasOne(() => UserPreference)
  declare preferences: HasOne<typeof UserPreference>

  @manyToMany(() => Genre, { pivotTable: 'user_genres' })
  declare favoriteGenres: ManyToMany<typeof Genre>

  @hasMany(() => Favorite)
  declare favorites: HasMany<typeof Favorite>

  @hasMany(() => Review)
  declare reviews: HasMany<typeof Review>

  @hasMany(() => Reservation)
  declare reservations: HasMany<typeof Reservation>

  get isAdmin() {
    return this.role === 'admin'
  }

  static accessTokens = DbAccessTokensProvider.forModel(User, {
    expiresIn: '30 days',
    prefix: 'prs_',
    table: 'auth_access_tokens',
  })
}
