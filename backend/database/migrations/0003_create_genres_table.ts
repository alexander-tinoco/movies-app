import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('genres', (table) => {
      table.increments('id')
      table.string('name', 60).notNullable().unique()
      table.string('slug', 60).notNullable().unique()
    })
  }

  async down() {
    this.schema.dropTable('genres')
  }
}
