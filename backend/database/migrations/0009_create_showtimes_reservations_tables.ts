import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('showtimes', (table) => {
      table.increments('id')
      table
        .integer('movie_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('movies')
        .onDelete('CASCADE')
      table
        .integer('room_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('rooms')
        .onDelete('CASCADE')
      table.dateTime('starts_at').notNullable()
      table.enum('language', ['dub', 'sub']).notNullable().defaultTo('dub')
      table.decimal('price', 8, 2).notNullable()
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
      /** Una sala no puede tener dos funciones que empiecen al mismo tiempo. */
      table.unique(['room_id', 'starts_at'])
      table.index(['movie_id', 'starts_at'])
    })

    this.schema.createTable('reservations', (table) => {
      table.increments('id')
      table
        .integer('user_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('users')
        .onDelete('CASCADE')
      table
        .integer('showtime_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('showtimes')
        .onDelete('CASCADE')
      table.string('code', 16).notNullable().unique()
      table.enum('status', ['confirmed', 'cancelled']).notNullable().defaultTo('confirmed')
      table.tinyint('seats_count').unsigned().notNullable()
      table.decimal('total', 10, 2).notNullable()
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
      table.index(['user_id', 'created_at'])
    })

    this.schema.createTable('reservation_seats', (table) => {
      table.increments('id')
      table
        .integer('reservation_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('reservations')
        .onDelete('CASCADE')
      table
        .integer('showtime_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('showtimes')
        .onDelete('CASCADE')
      table
        .integer('seat_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('seats')
        .onDelete('CASCADE')
      table.decimal('price', 8, 2).notNullable()
      /** Candado definitivo contra la doble reserva: un asiento por función. */
      table.unique(['showtime_id', 'seat_id'])
    })
  }

  async down() {
    this.schema.dropTable('reservation_seats')
    this.schema.dropTable('reservations')
    this.schema.dropTable('showtimes')
  }
}
