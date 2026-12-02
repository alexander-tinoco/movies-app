import type { HttpContext } from '@adonisjs/core/http'
import TicketScan from '#models/ticket_scan'
import Reservation from '#models/reservation'
import TicketService from '#services/ticket_service'
import { validateTicketValidator } from '#validators/catalog'

const MESSAGES = {
  valid: 'Boleto válido. Acceso permitido.',
  already_used: 'Este boleto ya se usó.',
  void: 'Boleto anulado (reserva cancelada).',
  invalid: 'QR no reconocido.',
} as const

const STATUS = { valid: 200, already_used: 409, void: 409, invalid: 422 } as const

export default class AdminTicketsController {
  /** POST /admin/tickets/validate — PLUS 02: valida el QR en la entrada. */
  async validate({ auth, request, response }: HttpContext) {
    const { payload, gate } = await request.validateUsing(validateTicketValidator)
    const { result, ticket } = await TicketService.validate(
      payload,
      auth.getUserOrFail().id,
      gate ?? null
    )

    let reservation = null
    if (ticket) {
      reservation = await Reservation.query()
        .where('id', ticket.reservationId)
        .preload('showtime', (s) =>
          s
            .preload('movie', (m) => m.select('id', 'title'))
            .preload('room', (r) => r.preload('cinema'))
        )
        .preload('seats', (rs) => rs.preload('seat'))
        .preload('user', (u) => u.select('id', 'full_name'))
        .first()
    }
    return response.status(STATUS[result]).send({
      result,
      message: MESSAGES[result],
      ticket: ticket && {
        id: ticket.id,
        status: ticket.status,
        usedAt: ticket.usedAt,
        usedGate: ticket.usedGate,
      },
      reservation: reservation && {
        code: reservation.code,
        holder: reservation.user.fullName,
        movie: reservation.showtime.movie.title,
        startsAt: reservation.showtime.startsAt,
        cinema: reservation.showtime.room.cinema.name,
        room: reservation.showtime.room.name,
        seats: reservation.seats.map((s) => s.seat.label),
      },
    })
  }

  /** GET /admin/tickets/scans — bitácora de escaneos. */
  async scans() {
    return {
      data: await TicketScan.query().orderBy('created_at', 'desc').orderBy('id', 'desc').limit(50),
    }
  }
}
