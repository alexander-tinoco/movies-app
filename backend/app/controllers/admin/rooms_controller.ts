import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import Room from '#models/room'
import Cinema from '#models/cinema'
import AppException from '#exceptions/app_exception'
import { createRoomValidator, updateRoomValidator } from '#validators/catalog'

const ROWS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'

export default class AdminRoomsController {
  /** GET /admin/rooms */
  async index() {
    return { data: await Room.query().preload('cinema').orderBy('cinema_id').orderBy('name') }
  }

  /** POST /admin/rooms — crea la sala y genera su mapa de asientos. */
  async store({ request, response }: HttpContext) {
    const data = await request.validateUsing(createRoomValidator)
    await Cinema.findOrFail(data.cinemaId)
    const accessible = new Set(data.accessibleSeats ?? [])
    const room = await db.transaction(async (trx) => {
      const r = await Room.create(
        {
          cinemaId: data.cinemaId,
          name: data.name,
          format: data.format,
          rowsCount: data.rowsCount,
          seatsPerRow: data.seatsPerRow,
        },
        { client: trx }
      )
      const seats = []
      for (let i = 0; i < data.rowsCount; i++) {
        for (let n = 1; n <= data.seatsPerRow; n++) {
          const row = ROWS[i]
          seats.push({
            room_id: r.id,
            row_label: row,
            number: n,
            type: accessible.has(`${row}${n}`)
              ? 'accessible'
              : data.format === 'VIP'
                ? 'vip'
                : 'standard',
          })
        }
      }
      await trx.table('seats').multiInsert(seats)
      return r
    })
    return response.created({ data: room, seats: data.rowsCount * data.seatsPerRow })
  }

  /** PUT /admin/rooms/:id — nombre y formato (el mapa de asientos no cambia). */
  async update({ params, request }: HttpContext) {
    const room = await Room.findOrFail(params.id)
    room.merge(await request.validateUsing(updateRoomValidator))
    await room.save()
    return { data: room }
  }

  /** DELETE /admin/rooms/:id — solo si no tiene funciones. */
  async destroy({ params, response }: HttpContext) {
    const room = await Room.findOrFail(params.id)
    if (await db.from('showtimes').where('room_id', room.id).first()) {
      throw AppException.conflict('La sala tiene funciones programadas.', 'HAS_SHOWTIMES')
    }
    await room.delete()
    return response.noContent()
  }
}
