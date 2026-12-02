import db from '@adonisjs/lucid/services/db'
import { DateTime } from 'luxon'
import type { NotificationType } from '#models/notification'

/**
 * Notificaciones internas. Se envían solo a quien activó ese tipo de aviso en
 * sus preferencias (estrenos o eventos). Se insertan en lote.
 */
export default class NotificationService {
  static async broadcast(
    kind: 'release' | 'event',
    title: string,
    body: string,
    data: Record<string, unknown>
  ) {
    const column = kind === 'release' ? 'notify_releases' : 'notify_events'
    const users = await db
      .from('users')
      .leftJoin('user_preferences', 'user_preferences.user_id', 'users.id')
      .where((q) =>
        q.where(`user_preferences.${column}`, true).orWhereNull('user_preferences.user_id')
      )
      .select('users.id')
    if (!users.length) return 0
    const now = DateTime.utc().toSQL({ includeOffset: false })
    const type: NotificationType = kind
    await db.table('notifications').multiInsert(
      users.map((u) => ({
        user_id: u.id,
        type,
        title,
        body,
        data: JSON.stringify(data),
        created_at: now,
      }))
    )
    return users.length
  }
}
