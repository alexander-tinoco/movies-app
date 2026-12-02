import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import Showtime from '#models/showtime'
import Movie from '#models/movie'
import Room from '#models/room'
import AppException from '#exceptions/app_exception'
import { createShowtimeValidator, updateShowtimeValidator } from '#validators/catalog'

/** Margen de limpieza entre funciones de la misma sala. */
const CLEANUP_MINUTES = 20

async function assertRoomFree(
  roomId: number,
  startsAt: DateTime,
  durationMinutes: number,
  ignoreId?: number
) {
  const end = startsAt.plus({ minutes: durationMinutes + CLEANUP_MINUTES })
  const q = db
    .from('showtimes')
    .join('movies', 'movies.id', 'showtimes.movie_id')
    .where('showtimes.room_id', roomId)
    .where('showtimes.starts_at', '<', end.toUTC().toSQL({ includeOffset: false })!)
    .whereRaw('DATE_ADD(showtimes.starts_at, INTERVAL (movies.duration_minutes + ?) MINUTE) > ?', [
      CLEANUP_MINUTES,
      startsAt.toUTC().toSQL({ includeOffset: false })!,
    ])
  if (ignoreId) q.whereNot('showtimes.id', ignoreId)
  const clash = await q.select('showtimes.id').first()
  if (clash) {
    throw AppException.conflict('La sala ya tiene una función en ese horario.', 'ROOM_BUSY', {
      showtimeId: clash.id,
    })
  }
}

export default class AdminShowtimesController {
  /** POST /admin/showtimes — evita funciones encimadas en la misma sala. */
  async store({ request, response }: HttpContext) {
    const { startsAt, ...data } = await request.validateUsing(createShowtimeValidator)
    const movie = await Movie.findOrFail(data.movieId)
    await Room.findOrFail(data.roomId)
    const start = DateTime.fromJSDate(startsAt)
    await assertRoomFree(data.roomId, start, movie.durationMinutes)
    const showtime = await Showtime.create({ ...data, startsAt: start })
    return response.created({ data: showtime })
  }

  /** PUT /admin/showtimes/:id — no se mueve una función con boletos vendidos. */
  async update({ params, request }: HttpContext) {
    const showtime = await Showtime.query().where('id', params.id).preload('movie').firstOrFail()
    const { startsAt, ...data } = await request.validateUsing(updateShowtimeValidator)
    if (startsAt) {
      const sold = await db.from('reservation_seats').where('showtime_id', showtime.id).first()
      if (sold) throw AppException.conflict('La función ya tiene boletos vendidos.', 'HAS_BOOKINGS')
      const start = DateTime.fromJSDate(startsAt)
      await assertRoomFree(showtime.roomId, start, showtime.movie.durationMinutes, showtime.id)
      showtime.startsAt = start
    }
    showtime.merge(data)
    await showtime.save()
    return { data: showtime }
  }

  /** DELETE /admin/showtimes/:id */
  async destroy({ params, response }: HttpContext) {
    const showtime = await Showtime.findOrFail(params.id)
    const sold = await db.from('reservations').where('showtime_id', showtime.id).first()
    if (sold)
      throw AppException.conflict('La función tiene reservas; no se puede borrar.', 'HAS_BOOKINGS')
    await showtime.delete()
    return response.noContent()
  }
}
