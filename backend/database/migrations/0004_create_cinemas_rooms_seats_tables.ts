import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('cinemas', (table) => {
      table.increments('id')
      table.string('name', 120).notNullable().unique()
      table.string('address', 200).notNullable()
      table.string('city', 80).notNullable()
      table.decimal('latitude', 9, 6).notNullable()
      table.decimal('longitude', 9, 6).notNullable()
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
    })

    this.schema.createTable('rooms', (table) => {
      table.increments('id')
      table
        .integer('cinema_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('cinemas')
        .onDelete('CASCADE')
      table.string('name', 40).notNullable()
      table.enum('format', ['2D', '3D', 'IMAX', 'VIP', '4DX']).notNullable().defaultTo('2D')
      table.tinyint('rows_count').unsigned().notNullable()
      table.tinyint('seats_per_row').unsigned().notNullable()
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
      table.unique(['cinema_id', 'name'])
    })

    this.schema.createTable('seats', (table) => {
      table.increments('id')
      table
        .integer('room_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('rooms')
        .onDelete('CASCADE')
      table.string('row_label', 2).notNullable()
      table.tinyint('number').unsigned().notNullable()
      table.enum('type', ['standard', 'accessible', 'vip']).notNullable().defaultTo('standard')
      table.unique(['room_id', 'row_label', 'number'])
    })
  }

  async down() {
    this.schema.dropTable('seats')
    this.schema.dropTable('rooms')
    this.schema.dropTable('cinemas')
  }
}
