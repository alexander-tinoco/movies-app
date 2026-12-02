import { test } from '@japa/runner'
import { newUser } from '#tests/helpers'

test.group('Favoritos', () => {
  test('agregar, repetir (idempotente), listar y quitar', async ({ client, assert }) => {
    const token = await newUser(client)
    ;(await client.post('/favorites').bearerToken(token).json({ movieId: 2 })).assertStatus(201)
    ;(await client.post('/favorites').bearerToken(token).json({ movieId: 2 })).assertStatus(200)
    const list = await client.get('/favorites').bearerToken(token)
    assert.deepEqual(
      list.body().data.map((m: any) => m.id),
      [2]
    )
    const detail = await client.get('/movies/2').bearerToken(token)
    assert.isTrue(detail.body().data.isFavorite)
    ;(await client.delete('/favorites/2').bearerToken(token)).assertStatus(204)
    ;(await client.delete('/favorites/2').bearerToken(token)).assertStatus(404)
  })

  test('película inexistente → 404', async ({ client }) => {
    const token = await newUser(client)
    ;(await client.post('/favorites').bearerToken(token).json({ movieId: 9999 })).assertStatus(404)
  })
})

test.group('Reseñas', () => {
  test('crear reseña recalcula el promedio; una por persona', async ({ client, assert }) => {
    const token = await newUser(client)
    const before = (await client.get('/movies/4')).body().data
    const res = await client
      .post('/reviews')
      .bearerToken(token)
      .json({ movieId: 4, rating: 1, comment: 'No conectó conmigo esta vez.' })
    res.assertStatus(201)
    const after = (await client.get('/movies/4')).body().data
    assert.equal(after.ratingsCount, before.ratingsCount + 1)
    assert.isBelow(after.ratingAvg, before.ratingAvg)
    const again = await client
      .post('/reviews')
      .bearerToken(token)
      .json({ movieId: 4, rating: 5, comment: 'Cambié de opinión totalmente.' })
    again.assertStatus(409)
  })

  test('calificación fuera de rango y comentario corto → 422', async ({ client }) => {
    const token = await newUser(client)
    ;(
      await client
        .post('/reviews')
        .bearerToken(token)
        .json({ movieId: 1, rating: 6, comment: 'Excelente película.' })
    ).assertStatus(422)
    ;(
      await client
        .post('/reviews')
        .bearerToken(token)
        .json({ movieId: 1, rating: 4, comment: 'ok' })
    ).assertStatus(422)
  })

  test('no se reseña un estreno futuro', async ({ client }) => {
    const token = await newUser(client)
    const res = await client
      .post('/reviews')
      .bearerToken(token)
      .json({ movieId: 7, rating: 4, comment: 'Se ve prometedora la verdad.' })
    res.assertStatus(422)
  })

  test('solo el autor edita su reseña → 403 para otros', async ({ client }) => {
    const author = await newUser(client)
    const other = await newUser(client)
    const created = await client
      .post('/reviews')
      .bearerToken(author)
      .json({ movieId: 5, rating: 4, comment: 'Muy entretenida de principio a fin.' })
    const id = created.body().data.id
    ;(await client.put(`/reviews/${id}`).bearerToken(other).json({ rating: 1 })).assertStatus(403)
    ;(await client.put(`/reviews/${id}`).bearerToken(author).json({ rating: 5 })).assertStatus(200)
  })
})
