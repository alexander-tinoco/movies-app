import type { HttpContext } from '@adonisjs/core/http'
import Favorite from '#models/favorite'
import Movie from '#models/movie'
import { favoriteValidator } from '#validators/catalog'

export default class FavoritesController {
  /** GET /favorites */
  async index({ auth }: HttpContext) {
    const rows = await Favorite.query()
      .where('user_id', auth.getUserOrFail().id)
      .preload('movie', (m) => m.preload('genres'))
      .orderBy('created_at', 'desc')
    return { data: rows.map((f) => ({ ...f.movie.serialize(), favoritedAt: f.createdAt })) }
  }

  /** POST /favorites — idempotente: si ya existe responde 200 con el registro. */
  async store({ auth, request, response }: HttpContext) {
    const { movieId } = await request.validateUsing(favoriteValidator)
    await Movie.findOrFail(movieId)
    const userId = auth.getUserOrFail().id
    const existing = await Favorite.query().where({ userId, movieId }).first()
    if (existing) return response.ok({ data: existing })
    return response.created({ data: await Favorite.create({ userId, movieId }) })
  }

  /** DELETE /favorites/:movieId */
  async destroy({ auth, params, response }: HttpContext) {
    const fav = await Favorite.query()
      .where({ userId: auth.getUserOrFail().id, movieId: params.movieId })
      .firstOrFail()
    await fav.delete()
    return response.noContent()
  }
}
