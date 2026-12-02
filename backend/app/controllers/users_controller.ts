import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import UserPreference from '#models/user_preference'
import { updateProfileValidator } from '#validators/auth'
import AppException from '#exceptions/app_exception'

export default class UsersController {
  private async profile(userId: number) {
    const prefs =
      (await UserPreference.query().where('user_id', userId).preload('preferredCinema').first()) ??
      (await UserPreference.create({ userId }))
    const genres = await db
      .from('user_genres')
      .join('genres', 'genres.id', 'user_genres.genre_id')
      .where('user_genres.user_id', userId)
      .select('genres.id', 'genres.name', 'genres.slug')
    const stats = await db
      .from('users')
      .where('users.id', userId)
      .select(
        db.raw('(select count(*) from favorites where user_id = users.id) as favorites'),
        db.raw('(select count(*) from reviews where user_id = users.id) as reviews'),
        db.raw(
          "(select count(*) from reservations where user_id = users.id and status = 'confirmed') as reservations"
        )
      )
      .first()
    return {
      preferences: prefs.serialize(),
      favoriteGenres: genres,
      stats: {
        favorites: Number(stats?.favorites ?? 0),
        reviews: Number(stats?.reviews ?? 0),
        reservations: Number(stats?.reservations ?? 0),
      },
    }
  }

  /** GET /users/me */
  async show({ auth }: HttpContext) {
    const user = auth.getUserOrFail()
    return { user: user.serialize(), ...(await this.profile(user.id)) }
  }

  /** PUT /users/me */
  async update({ auth, request }: HttpContext) {
    const user = auth.getUserOrFail()
    const data = await request.validateUsing(updateProfileValidator)

    if (data.preferredCinemaId) {
      const exists = await db.from('cinemas').where('id', data.preferredCinemaId).first()
      if (!exists) throw AppException.unprocessable('El cine no existe.', 'INVALID_CINEMA')
    }

    await db.transaction(async (trx) => {
      if (data.fullName) {
        user.useTransaction(trx)
        user.fullName = data.fullName
        await user.save()
      }
      const prefs = await UserPreference.firstOrCreate({ userId: user.id }, {}, { client: trx })
      prefs.merge({
        ...(data.preferredCinemaId !== undefined && { preferredCinemaId: data.preferredCinemaId }),
        ...(data.notifyReleases !== undefined && { notifyReleases: data.notifyReleases }),
        ...(data.notifyEvents !== undefined && { notifyEvents: data.notifyEvents }),
        ...(data.notifyPromotions !== undefined && { notifyPromotions: data.notifyPromotions }),
      })
      await prefs.save()
      if (data.genreIds) {
        const valid = await trx.from('genres').whereIn('id', data.genreIds).select('id')
        await user.related('favoriteGenres').sync(
          valid.map((g) => g.id),
          true,
          trx
        )
      }
    })
    return { user: user.serialize(), ...(await this.profile(user.id)) }
  }
}
