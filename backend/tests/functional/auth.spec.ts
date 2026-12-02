import { test } from '@japa/runner'
import { asDemo } from '#tests/helpers'

test.group('Auth', () => {
  test('registro crea usuario, preferencias y token', async ({ client, assert }) => {
    const res = await client.post('/auth/register').json({
      fullName: 'Nueva Persona',
      email: 'NUEVA@prism.test',
      password: 'Segura123',
      genreIds: [1, 2],
    })
    res.assertStatus(201)
    assert.match(res.body().token, /^prs_/)
    assert.equal(res.body().user.email, 'nueva@prism.test')
    assert.notProperty(res.body().user, 'password')
    const me = await client.get('/users/me').bearerToken(res.body().token)
    me.assertStatus(200)
    assert.lengthOf(me.body().favoriteGenres, 2)
  })

  test('correo repetido y contraseña débil → 422 con mensajes', async ({ client, assert }) => {
    const res = await client
      .post('/auth/register')
      .json({ fullName: 'Otra', email: 'demo@prism.test', password: 'debil' })
    res.assertStatus(422)
    const fields = res.body().error.details.map((d: any) => d.field)
    assert.includeMembers(fields, ['email', 'password'])
  })

  test('login incorrecto → 401', async ({ client }) => {
    const res = await client
      .post('/auth/login')
      .json({ email: 'demo@prism.test', password: 'Mala1234' })
    res.assertStatus(401)
    res.assertBodyContains({ error: { code: 'INVALID_CREDENTIALS' } })
  })

  test('ruta protegida sin token → 401', async ({ client }) => {
    ;(await client.get('/favorites')).assertStatus(401)
    ;(await client.get('/users/me').bearerToken('prs_falso.token')).assertStatus(401)
  })

  test('logout revoca el token', async ({ client }) => {
    const token = await asDemo(client)
    ;(await client.get('/auth/me').bearerToken(token)).assertStatus(200)
    ;(await client.post('/auth/logout').bearerToken(token)).assertStatus(204)
    ;(await client.get('/auth/me').bearerToken(token)).assertStatus(401)
  })

  test('las contraseñas se guardan con hash', async ({ assert }) => {
    const db = (await import('@adonisjs/lucid/services/db')).default
    const row = await db.from('users').where('email', 'demo@prism.test').first()
    assert.notEqual(row.password, 'Demo1234')
    assert.match(row.password, /^\$scrypt\$/)
  })
})
