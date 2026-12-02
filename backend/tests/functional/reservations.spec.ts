import { test } from '@japa/runner'
import { freeSeats, newUser } from '#tests/helpers'

test.group('Reservas', () => {
  test('reservar asientos crea boleto y notificación', async ({ client, assert }) => {
    const token = await newUser(client)
    const { show, seatIds } = await freeSeats(client)
    const res = await client
      .post('/reservations')
      .bearerToken(token)
      .json({ showtimeId: show.id, seatIds: seatIds.slice(0, 2) })
    res.assertStatus(201)
    assert.match(res.body().data.code, /^PRS-[A-Z0-9]{4}-[A-Z0-9]{2}$/)
    assert.equal(res.body().data.total, show.price * 2)
    assert.equal(res.body().data.ticket.status, 'active')
    const notes = await client.get('/notifications/me').bearerToken(token)
    assert.equal(notes.body().data[0].type, 'reservation')
    assert.equal(notes.body().meta.unread, 1)
    const map = (await client.get(`/showtimes/${show.id}/seats`)).body().data.seats
    assert.equal(map.find((s: any) => s.id === seatIds[0]).status, 'taken')
  })

  test('asiento ya vendido → 409 con los asientos en conflicto', async ({ client, assert }) => {
    const a = await newUser(client)
    const b = await newUser(client)
    const { show, seatIds } = await freeSeats(client, 4, 1)
    ;(
      await client
        .post('/reservations')
        .bearerToken(a)
        .json({ showtimeId: show.id, seatIds: [seatIds[0]] })
    ).assertStatus(201)
    const res = await client
      .post('/reservations')
      .bearerToken(b)
      .json({ showtimeId: show.id, seatIds: [seatIds[1], seatIds[0]] })
    res.assertStatus(409)
    assert.equal(res.body().error.code, 'SEATS_TAKEN')
    assert.deepEqual(res.body().error.details.seatIds, [seatIds[0]])
  })

  test('peticiones simultáneas por el mismo asiento: solo una gana', async ({ client, assert }) => {
    const { show, seatIds } = await freeSeats(client, 4, 2)
    const tokens = await Promise.all(Array.from({ length: 6 }, () => newUser(client)))
    const results = await Promise.all(
      tokens.map((t) =>
        client
          .post('/reservations')
          .bearerToken(t)
          .json({ showtimeId: show.id, seatIds: [seatIds[0]] })
      )
    )
    const statuses = results.map((r) => r.status()).sort()
    assert.deepEqual(statuses, [201, 409, 409, 409, 409, 409])
  })

  test('validaciones: más de 8, repetidos, asiento de otra sala', async ({ client }) => {
    const token = await newUser(client)
    const { show, seatIds } = await freeSeats(client, 9, 3)
    ;(
      await client
        .post('/reservations')
        .bearerToken(token)
        .json({ showtimeId: show.id, seatIds: seatIds.slice(0, 9) })
    ).assertStatus(422)
    ;(
      await client
        .post('/reservations')
        .bearerToken(token)
        .json({ showtimeId: show.id, seatIds: [seatIds[0], seatIds[0]] })
    ).assertStatus(422)
    const res = await client
      .post('/reservations')
      .bearerToken(token)
      .json({ showtimeId: show.id, seatIds: [999999] })
    res.assertStatus(422)
  })

  test('cancelar libera los asientos y anula el boleto', async ({ client, assert }) => {
    const a = await newUser(client)
    const b = await newUser(client)
    const { show, seatIds } = await freeSeats(client, 4, 4)
    const r = await client
      .post('/reservations')
      .bearerToken(a)
      .json({ showtimeId: show.id, seatIds: [seatIds[0]] })
    const id = r.body().data.id
    ;(await client.post(`/reservations/${id}/cancel`).bearerToken(b)).assertStatus(404)
    const c = await client.post(`/reservations/${id}/cancel`).bearerToken(a)
    c.assertStatus(200)
    assert.equal(c.body().data.status, 'cancelled')
    assert.equal(c.body().data.ticket.status, 'void')
    ;(
      await client
        .post('/reservations')
        .bearerToken(b)
        .json({ showtimeId: show.id, seatIds: [seatIds[0]] })
    ).assertStatus(201)
  })
})
