import Genre from '#models/genre'

export default class GenresController {
  /** GET /genres */
  async index() {
    return { data: await Genre.query().orderBy('name') }
  }
}
