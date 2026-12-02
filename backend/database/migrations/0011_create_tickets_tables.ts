import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * PLUS 02 · Boleto digital QR.
 * Cada reservación confirmada tiene un boleto con un nonce aleatorio; el QR lleva
 * una firma HMAC. El escaneo cambia el estado de forma atómica (active → used),
 * de modo que un segundo escaneo siempre se rechaza.
 */
export default class extends BaseSchema {
  async up() {
    this.schema.createTable('tickets', (table) => {
      table.increments('id')
      table
        .integer('reservation_id')
        .unsigned()
        .notNullable()
        .unique()
        .references('id')
        .inTable('reservations')
        .onDelete('CASCADE')
      table.string('nonce', 32).notNullable().unique()
      table.enum('status', ['active', 'used', 'void']).notNullable().defaultTo('active')
      table.timestamp('used_at').nullable()
      table
        .integer('used_by')
        .unsigned()
        .nullable()
        .references('id')
        .inTable('users')
        .onDelete('SET NULL')
      table.string('used_gate', 40).nullable()
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
    })

    this.schema.createTable('ticket_scans', (table) => {
      table.increments('id')
      table
        .integer('ticket_id')
        .unsigned()
        .nullable()
        .references('id')
        .inTable('tickets')
        .onDelete('CASCADE')
      table
        .integer('scanned_by')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('users')
        .onDelete('CASCADE')
      table.enum('result', ['valid', 'already_used', 'void', 'invalid']).notNullable()
      table.string('gate', 40).nullable()
      table.timestamp('created_at').notNullable()
    })
  }

  async down() {
    this.schema.dropTable('ticket_scans')
    this.schema.dropTable('tickets')
  }
}
