import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import User from '#models/user'
import UserPreference from '#models/user_preference'
import { loginValidator, registerValidator } from '#validators/auth'

export default class AuthController {
  /** POST /auth/register */
  async register({ request, response }: HttpContext) {
    const data = await request.validateUsing(registerValidator)
    const user = await db.transaction(async (trx) => {
      const u = await User.create(
        { fullName: data.fullName, email: data.email, password: data.password, role: 'user' },
        { client: trx }
      )
      await UserPreference.create({ userId: u.id }, { client: trx })
      if (data.genreIds?.length) {
        const valid = await trx.from('genres').whereIn('id', data.genreIds).select('id')
        await u.related('favoriteGenres').attach(
          valid.map((g) => g.id),
          trx
        )
      }
      return u
    })
    const token = await User.accessTokens.create(user)
    return response.created({ user: user.serialize(), token: token.value!.release() })
  }

  /** POST /auth/login */
  async login({ request }: HttpContext) {
    const { email, password } = await request.validateUsing(loginValidator)
    const user = await User.verifyCredentials(email, password)
    const token = await User.accessTokens.create(user)
    return { user: user.serialize(), token: token.value!.release() }
  }

  /** POST /auth/logout — revoca solo el token con el que se hizo la petición. */
  async logout({ auth, response }: HttpContext) {
    const user = auth.getUserOrFail()
    await User.accessTokens.delete(user, user.currentAccessToken.identifier)
    return response.noContent()
  }

  /** GET /auth/me */
  async me({ auth }: HttpContext) {
    return { user: auth.getUserOrFail().serialize() }
  }
}
