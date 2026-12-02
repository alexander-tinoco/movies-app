import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('notifications', (table) => {
      table.increments('id')
      table
        .integer('user_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('users')
        .onDelete('CASCADE')
      table.enum('type', ['release', 'event', 'reservation', 'system']).notNullable()
      table.string('title', 120).notNullable()
      table.string('body', 300).notNullable()
      table.json('data').nullable()
      table.timestamp('read_at').nullable()
      table.timestamp('created_at').notNullable()
      table.index(['user_id', 'read_at'])
    })
  }

  async down() {
    this.schema.dropTable('notifications')
  }
}
