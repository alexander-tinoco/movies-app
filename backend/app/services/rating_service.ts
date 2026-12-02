import db from '@adonisjs/lucid/services/db'

/** Recalcula el promedio (1–5) y el conteo de reseñas de una película. */
export async function recomputeRating(movieId: number) {
  const row = await db
    .from('reviews')
    .where('movie_id', movieId)
    .avg('rating as avg')
    .count('* as total')
    .first()
  await db
    .from('movies')
    .where('id', movieId)
    .update({
      rating_avg: row?.avg ? Math.round(Number(row.avg) * 100) / 100 : 0,
      ratings_count: Number(row?.total ?? 0),
    })
}
