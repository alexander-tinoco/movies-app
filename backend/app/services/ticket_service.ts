import { createHmac, randomBytes, timingSafeEqual } from 'node:crypto'
import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import env from '#start/env'
import Ticket from '#models/ticket'
import TicketScan from '#models/ticket_scan'

export type ScanResult = 'valid' | 'already_used' | 'void' | 'invalid'

const PREFIX = 'PRS1'

/**
 * PLUS 02 — Boleto digital con QR.
 * El QR contiene `PRS1.<ticketId>.<nonce>.<firma>`; la firma es un HMAC-SHA256
 * con la APP_KEY, así que un QR inventado o alterado se rechaza sin consultar
 * la base de datos. El nonce aleatorio evita adivinar boletos por id.
 */
export default class TicketService {
  static sign(ticketId: number, nonce: string) {
    return createHmac('sha256', env.get('APP_KEY'))
      .update(`${PREFIX}.${ticketId}.${nonce}`)
      .digest('base64url')
      .slice(0, 22)
  }

  static payloadFor(ticket: Pick<Ticket, 'id' | 'nonce'>) {
    return `${PREFIX}.${ticket.id}.${ticket.nonce}.${this.sign(ticket.id, ticket.nonce)}`
  }

  static newNonce() {
    return randomBytes(12).toString('base64url')
  }

  static async issue(reservationId: number, trx: TransactionClientContract) {
    return Ticket.create(
      { reservationId, nonce: this.newNonce(), status: 'active' },
      { client: trx }
    )
  }

  /** Devuelve el id del boleto si el formato y la firma son correctos. */
  static parse(payload: string): { ticketId: number; nonce: string } | null {
    const parts = payload.trim().split('.')
    if (parts.length !== 4 || parts[0] !== PREFIX) return null
    const ticketId = Number(parts[1])
    if (!Number.isInteger(ticketId) || ticketId <= 0) return null
    const expected = Buffer.from(this.sign(ticketId, parts[2]))
    const given = Buffer.from(parts[3])
    if (expected.length !== given.length || !timingSafeEqual(expected, given)) return null
    return { ticketId, nonce: parts[2] }
  }

  /**
   * Valida un boleto en la entrada. El cambio active → used es un UPDATE
   * condicional y atómico: si dos lectores escanean el mismo QR a la vez,
   * solo uno obtiene "valid". Cada intento queda en ticket_scans.
   */
  static async validate(payload: string, adminId: number, gate: string | null) {
    const parsed = this.parse(payload)
    let result: ScanResult = 'invalid'
    let ticket: Ticket | null = null

    if (parsed) {
      ticket = await Ticket.query()
        .where('id', parsed.ticketId)
        .where('nonce', parsed.nonce)
        .first()
      if (ticket) {
        const affected = await db
          .from('tickets')
          .where('id', ticket.id)
          .where('status', 'active')
          .update({
            status: 'used',
            used_at: DateTime.utc().toSQL({ includeOffset: false }),
            used_by: adminId,
            used_gate: gate,
            updated_at: DateTime.utc().toSQL({ includeOffset: false }),
          })
        const changed = Array.isArray(affected) ? Number(affected[0]) : Number(affected)
        if (changed === 1) result = 'valid'
        else {
          await ticket.refresh()
          result = ticket.status === 'void' ? 'void' : 'already_used'
        }
        await ticket.refresh()
      }
    }

    await TicketScan.create({ ticketId: ticket?.id ?? null, scannedBy: adminId, result, gate })
    return { result, ticket }
  }
}
