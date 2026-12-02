import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import Event from '#models/event'
import { eventListValidator } from '#validators/catalog'

export default class EventsController {
  /** GET /events — eventos próximos (festivales, preestrenos, maratones). */
  async index({ request }: HttpContext) {
    const f = await request.validateUsing(eventListValidator, { data: request.qs() })
    const q = Event.query().preload('cinema').preload('movie').orderBy('starts_at', 'asc')
    if (!f.includePast)
      q.where('starts_at', '>=', DateTime.utc().startOf('day').toSQL({ includeOffset: false })!)
    if (f.type) q.where('type', f.type)
    if (f.cinemaId) q.where('cinema_id', f.cinemaId)
    return { data: await q }
  }

  /** GET /events/:id */
  async show({ params }: HttpContext) {
    const event = await Event.query()
      .where('id', params.id)
      .preload('cinema')
      .preload('movie')
      .firstOrFail()
    return { data: event }
  }
}
