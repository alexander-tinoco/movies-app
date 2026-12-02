import type { ApiClient } from '@japa/api-client'

let counter = 0

export async function login(client: ApiClient, email: string, password: string) {
  const res = await client.post('/auth/login').json({ email, password })
  return res.body().token as string
}

export const asAdmin = (client: ApiClient) => login(client, 'admin@prism.test', 'Admin1234')
export const asDemo = (client: ApiClient) => login(client, 'demo@prism.test', 'Demo1234')

/** Crea un usuario nuevo y devuelve su token. */
export async function newUser(client: ApiClient) {
  counter++
  const email = `qa${Date.now()}${counter}@prism.test`
  const res = await client
    .post('/auth/register')
    .json({ fullName: 'Usuario QA', email, password: 'Prueba123' })
  return res.body().token as string
}

/** Una función futura con al menos `min` asientos libres no accesibles. */
export async function freeSeats(client: ApiClient, min = 4, skip = 0) {
  const shows = (await client.get('/showtimes')).body().data as any[]
  const show = shows.filter((s) => s.availableSeats >= min + 10)[skip]
  const map = (await client.get(`/showtimes/${show.id}/seats`)).body().data
  const seats = (map.seats as any[]).filter(
    (x) => x.status === 'available' && x.type !== 'accessible'
  )
  return { show, seatIds: seats.map((x) => x.id as number), roomId: show.roomId as number }
}
