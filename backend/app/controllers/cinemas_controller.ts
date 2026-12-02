import type { HttpContext } from '@adonisjs/core/http'
import Cinema from '#models/cinema'

export default class CinemasController {
  /** GET /cinemas — cines con ubicación simulada y sus salas. */
  async index() {
    return {
      data: await Cinema.query()
        .preload('rooms', (r) => r.orderBy('name'))
        .orderBy('name'),
    }
  }

  /** GET /cinemas/:id */
  async show({ params }: HttpContext) {
    return {
      data: await Cinema.query()
        .where('id', params.id)
        .preload('rooms', (r) => r.orderBy('name'))
        .firstOrFail(),
    }
  }
}
