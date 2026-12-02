import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('user_preferences', (table) => {
      table
        .integer('user_id')
        .unsigned()
        .primary()
        .references('id')
        .inTable('users')
        .onDelete('CASCADE')
      table
        .integer('preferred_cinema_id')
        .unsigned()
        .nullable()
        .references('id')
        .inTable('cinemas')
        .onDelete('SET NULL')
      table.boolean('notify_releases').notNullable().defaultTo(true)
      table.boolean('notify_events').notNullable().defaultTo(true)
      table.boolean('notify_promotions').notNullable().defaultTo(false)
      table.timestamp('updated_at').nullable()
    })

    this.schema.createTable('user_genres', (table) => {
      table
        .integer('user_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('users')
        .onDelete('CASCADE')
      table
        .integer('genre_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('genres')
        .onDelete('CASCADE')
      table.primary(['user_id', 'genre_id'])
    })
  }

  async down() {
    this.schema.dropTable('user_genres')
    this.schema.dropTable('user_preferences')
  }
}
