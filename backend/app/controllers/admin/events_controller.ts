import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import Event from '#models/event'
import { createEventValidator, updateEventValidator } from '#validators/catalog'
import NotificationService from '#services/notification_service'
import AppException from '#exceptions/app_exception'

const toDT = (d: Date | null | undefined) =>
  d ? DateTime.fromJSDate(d) : d === null ? null : undefined

export default class AdminEventsController {
  /** POST /admin/events — avisa a quien tiene activadas las notificaciones de eventos. */
  async store({ request, response }: HttpContext) {
    const { startsAt, endsAt, ...data } = await request.validateUsing(createEventValidator)
    const event = await Event.create({
      ...data,
      startsAt: DateTime.fromJSDate(startsAt),
      endsAt: toDT(endsAt) ?? null,
    })
    await NotificationService.broadcast(
      'event',
      'Nuevo evento',
      `${event.title} · ${event.startsAt.setZone('America/Mexico_City').setLocale('es').toFormat("d 'de' LLLL, HH:mm")}`,
      { eventId: event.id }
    )
    return response.created({ data: event })
  }

  /** PUT /admin/events/:id */
  async update({ params, request }: HttpContext) {
    const event = await Event.findOrFail(params.id)
    const { startsAt, endsAt, ...data } = await request.validateUsing(updateEventValidator)
    event.merge(data)
    if (startsAt) event.startsAt = DateTime.fromJSDate(startsAt)
    if (endsAt !== undefined) event.endsAt = toDT(endsAt) ?? null
    if (event.endsAt && event.endsAt <= event.startsAt) {
      throw AppException.unprocessable('El fin debe ser posterior al inicio.', 'INVALID_RANGE')
    }
    await event.save()
    return { data: event }
  }

  /** DELETE /admin/events/:id */
  async destroy({ params, response }: HttpContext) {
    await (await Event.findOrFail(params.id)).delete()
    return response.noContent()
  }
}
