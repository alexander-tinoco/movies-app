import type { HttpContext } from '@adonisjs/core/http'
import type { NextFn } from '@adonisjs/core/types/http'
import AppException from '#exceptions/app_exception'

/**
 * Autorización administrativa. Debe ir después del middleware `auth`.
 */
export default class AdminMiddleware {
  async handle({ auth }: HttpContext, next: NextFn) {
    const user = auth.getUserOrFail()
    if (user.role !== 'admin') {
      throw AppException.forbidden('Solo los administradores pueden realizar esta acción.')
    }
    return next()
  }
}
