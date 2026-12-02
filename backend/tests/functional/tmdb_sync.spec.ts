import { test } from '@japa/runner'
import testUtils from '@adonisjs/core/services/test_utils'
import { DateTime } from 'luxon'
import Movie from '#models/movie'
import TmdbService from '#services/tmdb_service'
import TmdbSyncService from '#services/tmdb_sync_service'
import { asAdmin, asDemo } from '#tests/helpers'

const today = DateTime.now()
const iso = (days: number) => today.plus({ days }).toISODate()!

/** Respuestas falsas con la misma forma que la API real de TMDB. */
function fakeTmdb() {
  const details: Record<number, any> = {
    9001: {
      id: 9001,
      title: 'Cometa Rojo',
      original_title: 'Red Comet',
      tagline: 'Nada vuelve igual.',
      overview: 'Una astronauta regresa a una Tierra que ya no la recuerda.',
      runtime: 128,
      release_date: iso(-10),
      poster_path: '/p1.jpg',
      backdrop_path: '/b1.jpg',
      popularity: 512.3,
      vote_average: 7.84,
      vote_count: 1200,
      genres: [{ id: 878, name: 'Ciencia ficción' }],
      release_dates: {
        results: [
          {
            iso_3166_1: 'MX',
            release_dates: [
              { type: 3, certification: 'B', release_date: `${iso(-8)}T00:00:00.000Z` },
            ],
          },
        ],
      },
      videos: {
        results: [
          { site: 'YouTube', type: 'Teaser', iso_639_1: 'en', key: 'teaser1' },
          { site: 'YouTube', type: 'Trailer', iso_639_1: 'es', key: 'trailerES' },
        ],
      },
      credits: {
        crew: [{ job: 'Director', name: 'Ana Ruiz' }],
        cast: [{ name: 'Lía Mar', character: 'Comandante', profile_path: '/c1.jpg' }],
      },
    },
    9002: {
      id: 9002,
      title: 'Los Últimos',
      original_title: 'Los Últimos',
      tagline: '',
      overview: '',
      runtime: 0,
      release_date: iso(5),
      poster_path: null,
      backdrop_path: null,
      popularity: 88,
      vote_average: 0,
      vote_count: 0,
      genres: [{ id: 27, name: 'Terror' }],
      release_dates: {
        results: [
          {
            iso_3166_1: 'US',
            release_dates: [
              { type: 3, certification: 'R', release_date: `${iso(5)}T00:00:00.000Z` },
            ],
          },
        ],
      },
      videos: { results: [] },
      credits: { crew: [], cast: [] },
    },
  }
  return async (input: string | URL | Request) => {
    const url = new URL(String(input))
    const path = url.pathname.replace('/3', '')
    let body: any
    if (path === '/genre/movie/list')
      body = {
        genres: [
          { id: 878, name: 'Ciencia ficción' },
          { id: 27, name: 'Terror' },
          { id: 99, name: 'Documental' },
        ],
      }
    else if (path === '/movie/now_playing') body = { results: [{ id: 9001 }], total_pages: 1 }
    else if (path === '/movie/upcoming')
      body = { results: [{ id: 9001 }, { id: 9002 }], total_pages: 1 }
    else if (path.startsWith('/movie/')) body = details[Number(path.split('/')[2])]
    else if (path === '/search/movie')
      body = {
        results: [
          { id: 9001, title: 'Cometa Rojo', release_date: iso(-10), poster_path: '/p1.jpg' },
        ],
        total_results: 1,
      }
    return new Response(JSON.stringify(body ?? {}), {
      status: body ? 200 : 404,
      headers: { 'content-type': 'application/json' },
    })
  }
}

test.group('TMDB', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())
  group.each.setup(() => {
    TmdbService.keyOverride = 'test-key'
    TmdbService.fetcher = fakeTmdb() as typeof fetch
    return () => {
      TmdbService.keyOverride = null
      TmdbService.fetcher = (...args) => fetch(...args)
    }
  })

  test('mapea detalle: clasificación MX, tráiler en español, reparto e imágenes', async ({
    assert,
  }) => {
    const m = await TmdbService.movie(9001)
    assert.equal(m.classification, 'B')
    assert.equal(m.trailerUrl, 'https://www.youtube.com/watch?v=trailerES')
    assert.equal(m.releaseDate, iso(-8)) // fecha de estreno en México
    assert.equal(m.posterUrl, 'https://image.tmdb.org/t/p/w500/p1.jpg')
    assert.equal(m.director, 'Ana Ruiz')
    assert.equal(m.cast[0].profileUrl, 'https://image.tmdb.org/t/p/w185/c1.jpg')
    assert.equal(m.originalTitle, 'Red Comet')
  })

  test('sin datos de MX usa la clasificación de EE. UU. y valores por defecto', async ({
    assert,
  }) => {
    const m = await TmdbService.movie(9002)
    assert.equal(m.classification, 'B15')
    assert.equal(m.durationMinutes, 100)
    assert.equal(m.synopsis, 'Sinopsis no disponible.')
    assert.isNull(m.trailerUrl)
  })

  test('sincroniza cartelera y estrenos sin duplicar, y archiva lo que salió', async ({
    assert,
  }) => {
    const first = await TmdbSyncService.run({ notify: false, schedule: false })
    assert.equal(first.created, 2)
    const comet = await Movie.findByOrFail('tmdb_id', 9001)
    const last = await Movie.findByOrFail('tmdb_id', 9002)
    assert.equal(comet.status, 'now_showing')
    assert.equal(last.status, 'upcoming')
    await comet.load('genres')
    assert.deepEqual(
      comet.genres.map((g) => g.name),
      ['Ciencia ficción']
    )

    const second = await TmdbSyncService.run({ notify: false, schedule: false })
    assert.equal(second.created, 0)
    assert.equal(second.updated, 2)

    // 9002 deja de aparecer en TMDB → se archiva
    const base = fakeTmdb()
    TmdbService.fetcher = (async (input: any) => {
      if (String(input).includes('/movie/upcoming')) {
        return new Response(JSON.stringify({ results: [], total_pages: 1 }), { status: 200 })
      }
      return base(input)
    }) as typeof fetch
    const third = await TmdbSyncService.run({ notify: false, schedule: false })
    assert.equal(third.archived, 1)
    await last.refresh()
    assert.equal(last.status, 'archived')
  })

  test('admin busca e importa desde TMDB; un usuario normal no puede', async ({
    client,
    assert,
  }) => {
    const admin = await asAdmin(client)
    const search = await client.get('/admin/tmdb/search').qs({ q: 'cometa' }).bearerToken(admin)
    search.assertStatus(200)
    assert.equal(search.body().data[0].tmdbId, 9001)
    const imp = await client
      .post('/admin/movies/import-tmdb')
      .bearerToken(admin)
      .json({ tmdbId: 9001 })
    imp.assertStatus(201)
    assert.equal(imp.body().data.trailerUrl, 'https://www.youtube.com/watch?v=trailerES')
    ;(await client.post('/admin/tmdb/sync').bearerToken(await asDemo(client))).assertStatus(403)
  })

  test('sin clave de TMDB responde 503 con código claro', async ({ client }) => {
    TmdbService.keyOverride = ''
    const res = await client.post('/admin/tmdb/sync').bearerToken(await asAdmin(client))
    res.assertStatus(503)
    res.assertBodyContains({ error: { code: 'TMDB_DISABLED' } })
  })
})
