import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import Showtime from '#models/showtime'
import Seat from '#models/seat'
import { showtimeListValidator } from '#validators/catalog'
import ReservationService from '#services/reservation_service'

export const LOCAL_ZONE = 'America/Mexico_City'

export default class ShowtimesController {
  /**
   * GET /showtimes?movieId=&cinemaId=&date=YYYY-MM-DD
   * La fecha se interpreta en hora local del cine; sin fecha, devuelve desde ahora.
   */
  async index({ request }: HttpContext) {
    const f = await request.validateUsing(showtimeListValidator, { data: request.qs() })
    const q = Showtime.query()
      .preload('movie', (m) =>
        m.select('id', 'title', 'classification', 'duration_minutes', 'art_palette', 'poster_url')
      )
      .preload('room', (r) => r.preload('cinema'))
      .orderBy('starts_at', 'asc')

    if (f.date) {
      const day = DateTime.fromJSDate(f.date).toISODate()!
      const start = DateTime.fromISO(day, { zone: LOCAL_ZONE }).startOf('day')
      const from = DateTime.max(start, DateTime.utc())
      q.where('starts_at', '>=', from.toUTC().toSQL({ includeOffset: false })!)
      q.where('starts_at', '<', start.plus({ days: 1 }).toUTC().toSQL({ includeOffset: false })!)
    } else {
      q.where('starts_at', '>=', DateTime.utc().toSQL({ includeOffset: false })!)
    }
    if (f.movieId) q.where('movie_id', f.movieId)
    if (f.cinemaId) q.whereHas('room', (r) => r.where('cinema_id', f.cinemaId!))

    const rows = await q.limit(200)
    const ids = rows.map((s) => s.id)
    const counts = ids.length
      ? await db
          .from('reservation_seats')
          .whereIn('showtime_id', ids)
          .groupBy('showtime_id')
          .select('showtime_id')
          .count('* as taken')
      : []
    const taken = new Map(counts.map((c) => [Number(c.showtime_id), Number(c.taken)]))
    return {
      data: rows.map((s) => {
        const capacity = s.room.rowsCount * s.room.seatsPerRow
        return {
          ...s.serialize(),
          capacity,
          availableSeats: capacity - (taken.get(s.id) ?? 0),
        }
      }),
    }
  }

  /** GET /showtimes/:id */
  async show({ params }: HttpContext) {
    const s = await Showtime.query()
      .where('id', params.id)
      .preload('movie', (m) => m.preload('genres'))
      .preload('room', (r) => r.preload('cinema'))
      .firstOrFail()
    return { data: s }
  }

  /** GET /showtimes/:id/seats — mapa de la sala con el estado de cada asiento. */
  async seats({ params }: HttpContext) {
    const s = await Showtime.query().where('id', params.id).preload('room').firstOrFail()
    const seats = await Seat.query()
      .where('room_id', s.roomId)
      .orderBy('row_label')
      .orderBy('number')
    const taken = new Set(await ReservationService.takenSeatIds(s.id))
    return {
      data: {
        showtimeId: s.id,
        price: s.price,
        rows: s.room.rowsCount,
        seatsPerRow: s.room.seatsPerRow,
        seats: seats.map((seat) => ({
          id: seat.id,
          row: seat.rowLabel,
          number: seat.number,
          label: seat.label,
          type: seat.type,
          status: taken.has(seat.id) ? 'taken' : 'available',
        })),
      },
    }
  }
}
