import { test } from '@japa/runner'

test.group('Catálogo', () => {
  test('cartelera actual paginada', async ({ client, assert }) => {
    const res = await client.get('/movies/now-showing').qs({ perPage: 4 })
    res.assertStatus(200)
    assert.equal(res.body().meta.total, 6)
    assert.lengthOf(res.body().data, 4)
    assert.isArray(res.body().data[0].genres)
  })

  test('próximos estrenos con días restantes y tráiler', async ({ client, assert }) => {
    const res = await client.get('/movies/upcoming')
    const titles = res.body().data.map((m: any) => m.title)
    // ordenados por fecha de estreno (otras suites pueden agregar estrenos más lejanos)
    assert.deepEqual(titles.slice(0, 2), ['Bruma', 'Jardín de Invierno'])
    assert.isAbove(res.body().data[0].daysUntilRelease, 0)
    assert.match(res.body().data[0].trailerUrl, /^https:\/\//)
  })

  test('filtro por género (slug) y búsqueda por título', async ({ client, assert }) => {
    const byGenre = await client.get('/movies').qs({ genre: 'terror' })
    assert.deepEqual(
      byGenre.body().data.map((m: any) => m.title),
      ['Bruma']
    )
    const search = await client.get('/movies/search').qs({ q: 'marea' })
    assert.deepEqual(
      search.body().data.map((m: any) => m.title),
      ['Marea Alta']
    )
    const none = await client.get('/movies/search').qs({ q: 'zzzz' })
    assert.lengthOf(none.body().data, 0)
  })

  test('filtro por año', async ({ client, assert }) => {
    const year = new Date().getFullYear()
    const res = await client.get('/movies').qs({ year, perPage: 50 })
    assert.isAbove(res.body().meta.total, 0)
    const old = await client.get('/movies').qs({ year: 1990 })
    assert.equal(old.body().meta.total, 0)
  })

  test('parámetros inválidos → 422', async ({ client }) => {
    ;(await client.get('/movies').qs({ perPage: 500 })).assertStatus(422)
    ;(await client.get('/movies').qs({ year: 1800 })).assertStatus(422)
    ;(await client.get('/movies/search')).assertStatus(422)
  })

  test('detalle 404 con formato de error', async ({ client }) => {
    const res = await client.get('/movies/99999')
    res.assertStatus(404)
    res.assertBodyContains({ error: { code: 'NOT_FOUND' } })
  })

  test('eventos, cines y funciones por fecha', async ({ client, assert }) => {
    assert.isAtLeast((await client.get('/events')).body().data.length, 3)
    const cinemas = (await client.get('/cinemas')).body().data
    assert.lengthOf(cinemas, 3)
    assert.property(cinemas[0], 'latitude')
    const tomorrow = new Date(Date.now() + 86400000).toISOString().slice(0, 10)
    const shows = await client.get('/showtimes').qs({ date: tomorrow, movieId: 1 })
    shows.assertStatus(200)
    assert.isAbove(shows.body().data.length, 0)
    assert.property(shows.body().data[0], 'availableSeats')
  })
})
