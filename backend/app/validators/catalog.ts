import vine from '@vinejs/vine'

const id = () => vine.number().positive().withoutDecimals()
const eventType = vine.enum(['festival', 'premiere', 'marathon', 'special'] as const)

export const favoriteValidator = vine.compile(vine.object({ movieId: id() }))

export const reviewValidator = vine.compile(
  vine.object({
    movieId: id(),
    rating: vine.number().withoutDecimals().min(1).max(5),
    comment: vine.string().trim().minLength(10).maxLength(1000),
  })
)

export const updateReviewValidator = vine.compile(
  vine.object({
    rating: vine.number().withoutDecimals().min(1).max(5).optional(),
    comment: vine.string().trim().minLength(10).maxLength(1000).optional(),
  })
)

export const eventListValidator = vine.compile(
  vine.object({
    type: eventType.optional(),
    cinemaId: id().optional(),
    includePast: vine.boolean().optional(),
  })
)

export const createEventValidator = vine.compile(
  vine.object({
    title: vine.string().trim().minLength(3).maxLength(160),
    type: eventType,
    description: vine.string().trim().minLength(10).maxLength(2000),
    cinemaId: id().nullable().optional(),
    movieId: id().nullable().optional(),
    startsAt: vine.date({ formats: ['YYYY-MM-DD HH:mm', 'iso8601'] }).afterOrEqual('today'),
    endsAt: vine
      .date({ formats: ['YYYY-MM-DD HH:mm', 'iso8601'] })
      .afterField('startsAt')
      .nullable()
      .optional(),
    imageUrl: vine.string().url().maxLength(500).nullable().optional(),
    artPalette: vine
      .string()
      .regex(/^[a-z_]{2,40}$/)
      .nullable()
      .optional(),
    capacity: vine.number().withoutDecimals().min(1).max(5000).nullable().optional(),
  })
)

export const updateEventValidator = vine.compile(
  vine.object({
    title: vine.string().trim().minLength(3).maxLength(160).optional(),
    type: eventType.optional(),
    description: vine.string().trim().minLength(10).maxLength(2000).optional(),
    cinemaId: id().nullable().optional(),
    movieId: id().nullable().optional(),
    startsAt: vine.date({ formats: ['YYYY-MM-DD HH:mm', 'iso8601'] }).optional(),
    endsAt: vine
      .date({ formats: ['YYYY-MM-DD HH:mm', 'iso8601'] })
      .nullable()
      .optional(),
    imageUrl: vine.string().url().maxLength(500).nullable().optional(),
    artPalette: vine
      .string()
      .regex(/^[a-z_]{2,40}$/)
      .nullable()
      .optional(),
    capacity: vine.number().withoutDecimals().min(1).max(5000).nullable().optional(),
  })
)

export const showtimeListValidator = vine.compile(
  vine.object({
    movieId: id().optional(),
    cinemaId: id().optional(),
    date: vine.date({ formats: ['YYYY-MM-DD'] }).optional(),
  })
)

export const createShowtimeValidator = vine.compile(
  vine.object({
    movieId: id(),
    roomId: id(),
    startsAt: vine.date({ formats: ['YYYY-MM-DD HH:mm', 'iso8601'] }).afterOrEqual('today'),
    language: vine.enum(['dub', 'sub'] as const),
    price: vine.number().min(0).max(5000),
  })
)

export const updateShowtimeValidator = vine.compile(
  vine.object({
    startsAt: vine.date({ formats: ['YYYY-MM-DD HH:mm', 'iso8601'] }).optional(),
    language: vine.enum(['dub', 'sub'] as const).optional(),
    price: vine.number().min(0).max(5000).optional(),
  })
)

export const createRoomValidator = vine.compile(
  vine.object({
    cinemaId: id(),
    name: vine.string().trim().minLength(1).maxLength(40),
    format: vine.enum(['2D', '3D', 'IMAX', 'VIP', '4DX'] as const),
    rowsCount: vine.number().withoutDecimals().min(1).max(26),
    seatsPerRow: vine.number().withoutDecimals().min(1).max(40),
    accessibleSeats: vine
      .array(vine.string().regex(/^[A-Z]\d{1,2}$/))
      .maxLength(20)
      .optional(),
  })
)

export const updateRoomValidator = vine.compile(
  vine.object({
    name: vine.string().trim().minLength(1).maxLength(40).optional(),
    format: vine.enum(['2D', '3D', 'IMAX', 'VIP', '4DX'] as const).optional(),
  })
)

export const reservationValidator = vine.compile(
  vine.object({
    showtimeId: id(),
    seatIds: vine.array(id()).minLength(1).maxLength(8).distinct(),
  })
)

export const validateTicketValidator = vine.compile(
  vine.object({
    payload: vine.string().trim().minLength(10).maxLength(200),
    gate: vine.string().trim().maxLength(40).optional(),
  })
)
