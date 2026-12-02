import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('events', (table) => {
      table.increments('id')
      table.string('title', 160).notNullable()
      table.enum('type', ['festival', 'premiere', 'marathon', 'special']).notNullable().index()
      table.text('description').notNullable()
      table
        .integer('cinema_id')
        .unsigned()
        .nullable()
        .references('id')
        .inTable('cinemas')
        .onDelete('SET NULL')
      table
        .integer('movie_id')
        .unsigned()
        .nullable()
        .references('id')
        .inTable('movies')
        .onDelete('SET NULL')
      table.dateTime('starts_at').notNullable().index()
      table.dateTime('ends_at').nullable()
      table.string('image_url', 500).nullable()
      table.string('art_palette', 40).nullable()
      table.smallint('capacity').unsigned().nullable()
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
    })
  }

  async down() {
    this.schema.dropTable('events')
  }
}
