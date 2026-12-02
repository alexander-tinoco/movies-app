import type { HttpContext } from '@adonisjs/core/http'
import vine from '@vinejs/vine'
import Cinema from '#models/cinema'

const cinemaValidator = vine.compile(
  vine.object({
    name: vine.string().trim().minLength(3).maxLength(80),
    address: vine.string().trim().minLength(5).maxLength(200),
    city: vine.string().trim().minLength(2).maxLength(80),
    latitude: vine.number().min(-90).max(90),
    longitude: vine.number().min(-180).max(180),
  })
)

export default class AdminCinemasController {
  /** POST /admin/cinemas */
  async store({ request, response }: HttpContext) {
    return response.created({
      data: await Cinema.create(await request.validateUsing(cinemaValidator)),
    })
  }
}
