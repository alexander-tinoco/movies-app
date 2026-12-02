import { BaseSchema } from '@adonisjs/lucid/schema'

/** Campos para guardar los datos que trae TMDB (fuente principal del catálogo). */
export default class extends BaseSchema {
  async up() {
    this.schema.alterTable('genres', (table) => {
      table.integer('tmdb_id').unsigned().nullable().unique()
    })
    this.schema.alterTable('movies', (table) => {
      table.string('original_title', 200).nullable()
      table.string('tagline', 300).nullable()
      table.string('director', 120).nullable()
      table.json('cast').nullable()
      table.decimal('tmdb_vote', 3, 1).notNullable().defaultTo(0)
      table.integer('tmdb_votes').unsigned().notNullable().defaultTo(0)
      table.dateTime('synced_at').nullable()
    })
  }

  async down() {
    this.schema.alterTable('movies', (table) => {
      table.dropColumn('original_title')
      table.dropColumn('tagline')
      table.dropColumn('director')
      table.dropColumn('cast')
      table.dropColumn('tmdb_vote')
      table.dropColumn('tmdb_votes')
      table.dropColumn('synced_at')
    })
    this.schema.alterTable('genres', (table) => {
      table.dropColumn('tmdb_id')
    })
  }
}
