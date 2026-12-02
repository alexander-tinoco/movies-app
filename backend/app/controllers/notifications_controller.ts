import type { HttpContext } from '@adonisjs/core/http'
import { DateTime } from 'luxon'
import Notification from '#models/notification'

export default class NotificationsController {
  /** GET /notifications/me */
  async index({ auth, request }: HttpContext) {
    const userId = auth.getUserOrFail().id
    const q = Notification.query()
      .where('user_id', userId)
      .orderBy('created_at', 'desc')
      .orderBy('id', 'desc')
    if (request.input('unread') === 'true') q.whereNull('read_at')
    const rows = await q.limit(100)
    const unread = await Notification.query()
      .where('user_id', userId)
      .whereNull('read_at')
      .count('* as total')
    return { data: rows, meta: { unread: Number(unread[0].$extras.total) } }
  }

  /** PATCH /notifications/:id/read */
  async read({ auth, params }: HttpContext) {
    const n = await Notification.query()
      .where({ id: params.id, userId: auth.getUserOrFail().id })
      .firstOrFail()
    if (!n.readAt) {
      n.readAt = DateTime.utc()
      await n.save()
    }
    return { data: n }
  }

  /** PATCH /notifications/read-all */
  async readAll({ auth }: HttpContext) {
    await Notification.query()
      .where('user_id', auth.getUserOrFail().id)
      .whereNull('read_at')
      .update({ read_at: DateTime.utc().toSQL({ includeOffset: false }) })
    return { ok: true }
  }
}
