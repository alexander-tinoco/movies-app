import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'

export const LOCAL_ZONE = 'America/Mexico_City'
const SLOTS = ['12:00', '15:10', '18:20', '21:30']

const priceFor = (format: string) =>
  format === 'VIP' ? 140 : format === 'IMAX' || format === '4DX' ? 120 : format === '3D' ? 95 : 85

/**
 * Programa funciones simuladas para los próximos días: cuatro horarios por
 * sala, rotando las películas en cartelera (las más populares primero).
 * Solo llena los huecos, así que se puede ejecutar varias veces sin duplicar.
 */
export default class ScheduleService {
  static async fill(days = 7) {
    const movies = await db
      .from('movies')
      .where('status', 'now_showing')
      .orderBy('popularity', 'desc')
      .limit(12)
      .select('id', 'duration_minutes')
    if (!movies.length) return 0
    const rooms = await db.from('rooms').orderBy('id').select('id', 'format')
    const today = DateTime.now().setZone(LOCAL_ZONE).startOf('day')
    const now = DateTime.utc()

    const existing = await db
      .from('showtimes')
      .where('starts_at', '>=', today.toUTC().toSQL({ includeOffset: false })!)
      .select('room_id', 'starts_at')
    const taken = new Set(
      existing.map(
        (e) => `${e.room_id}|${DateTime.fromJSDate(new Date(e.starts_at)).toUTC().toISO()}`
      )
    )

    const rows: Record<string, unknown>[] = []
    for (let d = 0; d < days; d++) {
      for (const [ri, room] of rooms.entries()) {
        for (const [si, slot] of SLOTS.entries()) {
          const [h, min] = slot.split(':').map(Number)
          const start = today.plus({ days: d }).set({ hour: h, minute: min }).toUTC()
          if (start < now || taken.has(`${room.id}|${start.toISO()}`)) continue
          const movie = movies[(ri * 2 + si + d) % movies.length]
          rows.push({
            movie_id: movie.id,
            room_id: room.id,
            starts_at: start.toSQL({ includeOffset: false }),
            language: si % 2 === 0 ? 'sub' : 'dub',
            price: priceFor(room.format),
            created_at: now.toSQL({ includeOffset: false }),
            updated_at: now.toSQL({ includeOffset: false }),
          })
        }
      }
    }
    if (rows.length) await db.table('showtimes').multiInsert(rows)
    return rows.length
  }

  /** Borra funciones futuras sin boletos de películas que salieron de cartelera. */
  static async pruneArchived() {
    const ids = await db
      .from('showtimes')
      .join('movies', 'movies.id', 'showtimes.movie_id')
      .where('movies.status', '!=', 'now_showing')
      .where('showtimes.starts_at', '>', DateTime.utc().toSQL({ includeOffset: false })!)
      .whereNotExists((q) =>
        q.from('reservations').whereColumn('reservations.showtime_id', 'showtimes.id')
      )
      .select('showtimes.id')
    if (ids.length)
      await db
        .from('showtimes')
        .whereIn(
          'id',
          ids.map((r) => r.id)
        )
        .delete()
    return ids.length
  }
}
