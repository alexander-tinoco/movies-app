import vine from '@vinejs/vine'

const classification = vine.enum(['AA', 'A', 'B', 'B15', 'C', 'D'] as const)
const status = vine.enum(['now_showing', 'upcoming', 'archived'] as const)

export const movieListValidator = vine.compile(
  vine.object({
    page: vine.number().positive().withoutDecimals().optional(),
    perPage: vine.number().positive().withoutDecimals().max(50).optional(),
    genre: vine.string().trim().maxLength(60).optional(),
    year: vine.number().withoutDecimals().min(1900).max(2100).optional(),
    status: status.optional(),
    sort: vine.enum(['popularity', 'release', 'rating', 'title'] as const).optional(),
  })
)

export const movieSearchValidator = vine.compile(
  vine.object({
    q: vine.string().trim().minLength(1).maxLength(100),
    genre: vine.string().trim().maxLength(60).optional(),
    year: vine.number().withoutDecimals().min(1900).max(2100).optional(),
    page: vine.number().positive().withoutDecimals().optional(),
    perPage: vine.number().positive().withoutDecimals().max(50).optional(),
  })
)

const movieFields = {
  title: vine.string().trim().minLength(1).maxLength(160),
  synopsis: vine.string().trim().minLength(10).maxLength(4000),
  classification,
  durationMinutes: vine.number().withoutDecimals().min(1).max(600),
  releaseDate: vine.date({ formats: ['YYYY-MM-DD'] }),
  posterUrl: vine.string().url().maxLength(500).nullable().optional(),
  backdropUrl: vine.string().url().maxLength(500).nullable().optional(),
  trailerUrl: vine.string().url().maxLength(500).nullable().optional(),
  artPalette: vine
    .string()
    .regex(/^[a-z_]{2,40}$/)
    .nullable()
    .optional(),
  popularity: vine.number().min(0).max(999999).optional(),
  status,
  genreIds: vine
    .array(vine.number().positive().withoutDecimals())
    .minLength(1)
    .maxLength(6)
    .distinct(),
}

export const createMovieValidator = vine.compile(vine.object(movieFields))

export const updateMovieValidator = vine.compile(
  vine.object({
    title: movieFields.title.optional(),
    synopsis: movieFields.synopsis.optional(),
    classification: classification.optional(),
    durationMinutes: movieFields.durationMinutes.optional(),
    releaseDate: vine.date({ formats: ['YYYY-MM-DD'] }).optional(),
    posterUrl: vine.string().url().maxLength(500).nullable().optional(),
    backdropUrl: vine.string().url().maxLength(500).nullable().optional(),
    trailerUrl: vine.string().url().maxLength(500).nullable().optional(),
    artPalette: vine
      .string()
      .regex(/^[a-z_]{2,40}$/)
      .nullable()
      .optional(),
    popularity: vine.number().min(0).max(999999).optional(),
    status: status.optional(),
    genreIds: vine
      .array(vine.number().positive().withoutDecimals())
      .minLength(1)
      .maxLength(6)
      .distinct()
      .optional(),
  })
)

export const tmdbImportValidator = vine.compile(
  vine.object({ tmdbId: vine.number().positive().withoutDecimals() })
)
