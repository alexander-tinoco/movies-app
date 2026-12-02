import type { HttpContext } from '@adonisjs/core/http'
import Reservation from '#models/reservation'
import AppException from '#exceptions/app_exception'
import { reservationValidator } from '#validators/catalog'
import ReservationService from '#services/reservation_service'
import TicketService from '#services/ticket_service'

import type { ModelQueryBuilderContract } from '@adonisjs/lucid/types/model'

function withDetails(q: ModelQueryBuilderContract<typeof Reservation, Reservation>) {
  return q
    .preload('showtime', (s) =>
      s
        .preload('movie', (m) =>
          m.select('id', 'title', 'classification', 'duration_minutes', 'art_palette', 'poster_url')
        )
        .preload('room', (r) => r.preload('cinema'))
    )
    .preload('seats', (rs) => rs.preload('seat'))
    .preload('ticket')
}

export default class ReservationsController {
  private async own(auth: HttpContext['auth'], id: number) {
    const reservation = await withDetails(Reservation.query().where('id', id)).firstOrFail()
    const user = auth.getUserOrFail()
    if (reservation.userId !== user.id && user.role !== 'admin') {
      throw AppException.notFound('Reserva')
    }
    return reservation
  }

  /** POST /reservations — 201, o 409 si algún asiento ya está ocupado. */
  async store({ auth, request, response }: HttpContext) {
    const { showtimeId, seatIds } = await request.validateUsing(reservationValidator)
    const created = await ReservationService.create(auth.getUserOrFail().id, showtimeId, seatIds)
    const reservation = await withDetails(Reservation.query().where('id', created.id)).firstOrFail()
    return response.created({ data: reservation })
  }

  /** GET /reservations/me */
  async mine({ auth }: HttpContext) {
    const rows = await withDetails(
      Reservation.query().where('user_id', auth.getUserOrFail().id)
    ).orderBy('created_at', 'desc')
    return { data: rows }
  }

  /** GET /reservations/:id */
  async show({ auth, params }: HttpContext) {
    return { data: await this.own(auth, params.id) }
  }

  /** POST /reservations/:id/cancel */
  async cancel({ auth, params }: HttpContext) {
    const reservation = await this.own(auth, params.id)
    await ReservationService.cancel(reservation)
    return { data: await this.own(auth, params.id) }
  }

  /** GET /reservations/:id/ticket — PLUS 02: datos del pase y contenido firmado del QR. */
  async ticket({ auth, params }: HttpContext) {
    const r = await this.own(auth, params.id)
    if (!r.ticket) throw AppException.notFound('Boleto')
    return {
      data: {
        id: r.ticket.id,
        status: r.ticket.status,
        usedAt: r.ticket.usedAt,
        qrPayload: TicketService.payloadFor(r.ticket),
        code: r.code,
        movie: r.showtime.movie,
        startsAt: r.showtime.startsAt,
        language: r.showtime.language,
        cinema: r.showtime.room.cinema.name,
        room: r.showtime.room.name,
        format: r.showtime.room.format,
        seats: r.seats.map((s) => s.seat.label),
        total: r.total,
      },
    }
  }
}
