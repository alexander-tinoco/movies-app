import { test } from '@japa/runner'
import { asAdmin, asDemo, freeSeats, newUser } from '#tests/helpers'

test.group('Admin', () => {
  test('usuario normal → 403 en rutas admin', async ({ client }) => {
    const token = await asDemo(client)
    ;(await client.get('/admin/stats').bearerToken(token)).assertStatus(403)
    ;(await client.post('/admin/movies').bearerToken(token).json({})).assertStatus(403)
  })

  test('estadísticas del panel', async ({ client, assert }) => {
    const res = await client.get('/admin/stats').bearerToken(await asAdmin(client))
    res.assertStatus(200)
    assert.lengthOf(res.body().data.reservationsLast7Days, 7)
    assert.isAbove(res.body().data.reservations, 0)
  })

  test('crear estreno notifica a quien lo pidió', async ({ client, assert }) => {
    const admin = await asAdmin(client)
    const release = new Date(Date.now() + 30 * 86400000).toISOString().slice(0, 10)
    const res = await client
      .post('/admin/movies')
      .bearerToken(admin)
      .json({
        title: 'Faro',
        synopsis: 'Un guardafaros recibe mensajes de un barco que naufragó hace un siglo.',
        classification: 'B',
        durationMinutes: 104,
        releaseDate: release,
        status: 'upcoming',
        genreIds: [9],
      })
    res.assertStatus(201)
    const notes = await client.get('/notifications/me').bearerToken(await asDemo(client))
    assert.isTrue(
      notes.body().data.some((n: any) => n.type === 'release' && n.body.includes('Faro'))
    )
  })

  test('función encimada en la misma sala → 409', async ({ client }) => {
    const admin = await asAdmin(client)
    const { show } = await freeSeats(client)
    const res = await client.post('/admin/showtimes').bearerToken(admin).json({
      movieId: show.movieId,
      roomId: show.roomId,
      startsAt: show.startsAt,
      language: 'sub',
      price: 90,
    })
    res.assertStatus(409)
    res.assertBodyContains({ error: { code: 'ROOM_BUSY' } })
  })

  test('crear sala genera sus asientos', async ({ client, assert }) => {
    const res = await client
      .post('/admin/rooms')
      .bearerToken(await asAdmin(client))
      .json({
        cinemaId: 1,
        name: 'Sala 9',
        format: '2D',
        rowsCount: 5,
        seatsPerRow: 6,
        accessibleSeats: ['A1'],
      })
    res.assertStatus(201)
    assert.equal(res.body().seats, 30)
  })
})

test.group('PLUS 02 · Boleto QR', () => {
  async function bookedTicket(client: any) {
    const token = await newUser(client)
    const { show, seatIds } = await freeSeats(client, 4, 5)
    const r = await client
      .post('/reservations')
      .bearerToken(token)
      .json({ showtimeId: show.id, seatIds: [seatIds[0]] })
    const ticket = await client.get(`/reservations/${r.body().data.id}/ticket`).bearerToken(token)
    return {
      token,
      reservationId: r.body().data.id,
      payload: ticket.body().data.qrPayload as string,
    }
  }

  test('primer escaneo válido, segundo rechazado como ya usado', async ({ client, assert }) => {
    const admin = await asAdmin(client)
    const { payload } = await bookedTicket(client)
    const first = await client
      .post('/admin/tickets/validate')
      .bearerToken(admin)
      .json({ payload, gate: 'Puerta 1' })
    first.assertStatus(200)
    assert.equal(first.body().result, 'valid')
    assert.lengthOf(first.body().reservation.seats, 1)
    const second = await client
      .post('/admin/tickets/validate')
      .bearerToken(admin)
      .json({ payload, gate: 'Puerta 2' })
    second.assertStatus(409)
    assert.equal(second.body().result, 'already_used')
    assert.equal(second.body().ticket.usedGate, 'Puerta 1')
  })

  test('QR alterado → 422 invalid y queda en la bitácora', async ({ client, assert }) => {
    const admin = await asAdmin(client)
    const { payload } = await bookedTicket(client)
    const forged = payload.replace(/\.(\d+)\./, (_m, id) => `.${Number(id) + 1}.`)
    const res = await client
      .post('/admin/tickets/validate')
      .bearerToken(admin)
      .json({ payload: forged })
    res.assertStatus(422)
    assert.equal(res.body().result, 'invalid')
    const scans = await client.get('/admin/tickets/scans').bearerToken(admin)
    assert.equal(scans.body().data[0].result, 'invalid')
  })

  test('boleto de reserva cancelada → void', async ({ client, assert }) => {
    const admin = await asAdmin(client)
    const { token, reservationId, payload } = await bookedTicket(client)
    await client.post(`/reservations/${reservationId}/cancel`).bearerToken(token)
    const res = await client.post('/admin/tickets/validate').bearerToken(admin).json({ payload })
    res.assertStatus(409)
    assert.equal(res.body().result, 'void')
  })

  test('escaneos simultáneos del mismo QR: solo uno es válido', async ({ client, assert }) => {
    const admin = await asAdmin(client)
    const { payload } = await bookedTicket(client)
    const results = await Promise.all(
      Array.from({ length: 4 }, () =>
        client.post('/admin/tickets/validate').bearerToken(admin).json({ payload })
      )
    )
    assert.equal(results.filter((r) => r.body().result === 'valid').length, 1)
  })

  test('validar requiere admin', async ({ client }) => {
    const { token, payload } = await bookedTicket(client)
    ;(
      await client.post('/admin/tickets/validate').bearerToken(token).json({ payload })
    ).assertStatus(403)
  })
})
