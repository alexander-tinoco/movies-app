import db from '@adonisjs/lucid/services/db'
import { DateTime } from 'luxon'

export default class StatsController {
  /** GET /admin/stats — KPIs del panel. */
  async index() {
    const since = DateTime.utc().minus({ days: 6 }).startOf('day')
    const [movies, users, reservations, revenue, upcomingShows, scans] = await Promise.all([
      db.from('movies').whereNot('status', 'archived').count('* as n').first(),
      db.from('users').where('role', 'user').count('* as n').first(),
      db.from('reservations').where('status', 'confirmed').count('* as n').first(),
      db.from('reservations').where('status', 'confirmed').sum('total as n').first(),
      db
        .from('showtimes')
        .where('starts_at', '>=', DateTime.utc().toSQL({ includeOffset: false })!)
        .count('* as n')
        .first(),
      db.from('ticket_scans').groupBy('result').select('result').count('* as n'),
    ])
    const byDay = await db
      .from('reservations')
      .where('status', 'confirmed')
      .where('created_at', '>=', since.toSQL({ includeOffset: false })!)
      .groupByRaw('DATE(created_at)')
      .select(db.raw('DATE(created_at) as day'))
      .count('* as n')
    const dayMap = new Map(
      byDay.map((r) => [DateTime.fromJSDate(new Date(r.day)).toISODate(), Number(r.n)])
    )
    const topMovies = await db
      .from('reservations')
      .join('showtimes', 'showtimes.id', 'reservations.showtime_id')
      .join('movies', 'movies.id', 'showtimes.movie_id')
      .where('reservations.status', 'confirmed')
      .groupBy('movies.id', 'movies.title')
      .select('movies.id', 'movies.title')
      .sum('reservations.seats_count as seats')
      .orderBy('seats', 'desc')
      .limit(5)

    return {
      data: {
        movies: Number(movies?.n ?? 0),
        users: Number(users?.n ?? 0),
        reservations: Number(reservations?.n ?? 0),
        revenue: Number(revenue?.n ?? 0),
        upcomingShowtimes: Number(upcomingShows?.n ?? 0),
        scans: Object.fromEntries(scans.map((s) => [s.result, Number(s.n)])),
        reservationsLast7Days: Array.from({ length: 7 }, (_, i) => {
          const d = since.plus({ days: i }).toISODate()!
          return { day: d, count: dayMap.get(d) ?? 0 }
        }),
        topMovies: topMovies.map((m) => ({ id: m.id, title: m.title, seats: Number(m.seats) })),
      },
    }
  }
}
