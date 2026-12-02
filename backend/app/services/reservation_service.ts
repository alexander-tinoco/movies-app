import { randomInt } from 'node:crypto'
import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import AppException from '#exceptions/app_exception'
import Reservation from '#models/reservation'
import ReservationSeat from '#models/reservation_seat'
import Seat from '#models/seat'
import Showtime from '#models/showtime'
import Notification from '#models/notification'
import TicketService from '#services/ticket_service'

const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
const pick = (n: number) =>
  Array.from({ length: n }, () => ALPHABET[randomInt(ALPHABET.length)]).join('')

/**
 * Reserva simulada sin doble venta. Tres capas:
 * 1. Transacción con SELECT … FOR UPDATE sobre la función: las reservas de la
 *    misma función se atienden de una en una.
 * 2. Revisión de asientos ocupados dentro de esa transacción (409 con la lista).
 * 3. UNIQUE(showtime_id, seat_id) en reservation_seats como última defensa.
 */
export default class ReservationService {
  static newCode() {
    return `PRS-${pick(4)}-${pick(2)}`
  }

  static async takenSeatIds(showtimeId: number) {
    const rows = await db
      .from('reservation_seats')
      .where('showtime_id', showtimeId)
      .select('seat_id')
    return rows.map((r) => Number(r.seat_id))
  }

  static async create(userId: number, showtimeId: number, seatIds: number[]) {
    try {
      return await db.transaction(async (trx) => {
        const showtime = await Showtime.query({ client: trx })
          .where('id', showtimeId)
          .forUpdate()
          .preload('movie')
          .first()
        if (!showtime) throw AppException.notFound('Función')
        if (showtime.startsAt < DateTime.utc()) {
          throw AppException.unprocessable('La función ya comenzó.', 'SHOWTIME_STARTED')
        }

        const seats = await Seat.query({ client: trx })
          .whereIn('id', seatIds)
          .where('room_id', showtime.roomId)
        if (seats.length !== seatIds.length) {
          throw AppException.unprocessable(
            'Algún asiento no pertenece a esta sala.',
            'INVALID_SEATS'
          )
        }

        const taken = await trx
          .from('reservation_seats')
          .where('showtime_id', showtimeId)
          .whereIn('seat_id', seatIds)
          .select('seat_id')
        if (taken.length) {
          throw AppException.conflict('Uno o más asientos ya fueron reservados.', 'SEATS_TAKEN', {
            seatIds: taken.map((t) => Number(t.seat_id)),
          })
        }

        const price = Number(showtime.price)
        const reservation = await Reservation.create(
          {
            userId,
            showtimeId,
            code: this.newCode(),
            status: 'confirmed',
            seatsCount: seats.length,
            total: Math.round(price * seats.length * 100) / 100,
          },
          { client: trx }
        )
        await ReservationSeat.createMany(
          seats.map((s) => ({ reservationId: reservation.id, showtimeId, seatId: s.id, price })),
          { client: trx }
        )
        await TicketService.issue(reservation.id, trx)

        const labels = seats
          .map((s) => s.label)
          .sort()
          .join(', ')
        await Notification.create(
          {
            userId,
            type: 'reservation',
            title: 'Reserva confirmada',
            body: `${showtime.movie.title} · ${showtime.startsAt.setZone('America/Mexico_City').setLocale('es').toFormat('ccc d LLL, HH:mm')} · Asientos ${labels}`,
            data: { reservationId: reservation.id, code: reservation.code },
          },
          { client: trx }
        )
        return reservation
      })
    } catch (error) {
      if ((error as { code?: string }).code === 'ER_DUP_ENTRY') {
        throw AppException.conflict('Uno o más asientos ya fueron reservados.', 'SEATS_TAKEN')
      }
      throw error
    }
  }

  /** Cancela, libera los asientos y anula el boleto. */
  static async cancel(reservation: Reservation) {
    if (reservation.status === 'cancelled') {
      throw AppException.conflict('La reserva ya estaba cancelada.', 'ALREADY_CANCELLED')
    }
    await db.transaction(async (trx) => {
      reservation.useTransaction(trx)
      const ticket = await trx.from('tickets').where('reservation_id', reservation.id).first()
      if (ticket?.status === 'used') {
        throw AppException.conflict('El boleto ya se usó; no se puede cancelar.', 'TICKET_USED')
      }
      await trx.from('reservation_seats').where('reservation_id', reservation.id).delete()
      await trx.from('tickets').where('reservation_id', reservation.id).update({ status: 'void' })
      reservation.status = 'cancelled'
      await reservation.save()
    })
    return reservation
  }
}
