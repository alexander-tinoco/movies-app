import vine from '@vinejs/vine'

/** Contraseña: mínimo 8 caracteres, una mayúscula y un número. */
const password = vine
  .string()
  .minLength(8)
  .maxLength(72)
  .regex(/^(?=.*[A-Z])(?=.*\d).+$/)

export const registerValidator = vine.compile(
  vine.object({
    fullName: vine.string().trim().minLength(2).maxLength(120),
    email: vine
      .string()
      .trim()
      .email()
      .normalizeEmail({ all_lowercase: true })
      .unique(async (db, value) => !(await db.from('users').where('email', value).first())),
    password,
    genreIds: vine
      .array(vine.number().positive().withoutDecimals())
      .maxLength(12)
      .distinct()
      .optional(),
  })
)

export const loginValidator = vine.compile(
  vine.object({
    email: vine.string().trim().email().normalizeEmail({ all_lowercase: true }),
    password: vine.string().minLength(1).maxLength(72),
  })
)

export const updateProfileValidator = vine.compile(
  vine.object({
    fullName: vine.string().trim().minLength(2).maxLength(120).optional(),
    preferredCinemaId: vine.number().positive().withoutDecimals().nullable().optional(),
    notifyReleases: vine.boolean().optional(),
    notifyEvents: vine.boolean().optional(),
    notifyPromotions: vine.boolean().optional(),
    genreIds: vine
      .array(vine.number().positive().withoutDecimals())
      .maxLength(12)
      .distinct()
      .optional(),
  })
)
