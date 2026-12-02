import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('movies', (table) => {
      table.increments('id')
      table.integer('tmdb_id').unsigned().nullable().unique()
      table.string('title', 160).notNullable().index()
      table.text('synopsis').notNullable()
      table.enum('classification', ['AA', 'A', 'B', 'B15', 'C', 'D']).notNullable()
      table.smallint('duration_minutes').unsigned().notNullable()
      table.date('release_date').notNullable().index()
      table.string('poster_url', 500).nullable()
      table.string('backdrop_url', 500).nullable()
      table.string('trailer_url', 500).nullable()
      /** Colores del arte generado cuando no hay póster (degradado de 3 paradas). */
      table.string('art_palette', 40).nullable()
      table.decimal('popularity', 8, 2).notNullable().defaultTo(0)
      table.decimal('rating_avg', 3, 2).notNullable().defaultTo(0)
      table.integer('ratings_count').unsigned().notNullable().defaultTo(0)
      table
        .enum('status', ['now_showing', 'upcoming', 'archived'])
        .notNullable()
        .defaultTo('upcoming')
        .index()
      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()
    })

    this.schema.createTable('movie_genres', (table) => {
      table
        .integer('movie_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('movies')
        .onDelete('CASCADE')
      table
        .integer('genre_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('genres')
        .onDelete('CASCADE')
      table.primary(['movie_id', 'genre_id'])
    })
  }

  async down() {
    this.schema.dropTable('movie_genres')
    this.schema.dropTable('movies')
  }
}
