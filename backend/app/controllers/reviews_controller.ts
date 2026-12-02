import type { HttpContext } from '@adonisjs/core/http'
import Review from '#models/review'
import Movie from '#models/movie'
import AppException from '#exceptions/app_exception'
import { reviewValidator, updateReviewValidator } from '#validators/catalog'
import { recomputeRating } from '#services/rating_service'

export default class ReviewsController {
  /** POST /reviews — una reseña por usuario y película (409 si ya existe). */
  async store({ auth, request, response }: HttpContext) {
    const data = await request.validateUsing(reviewValidator)
    const movie = await Movie.findOrFail(data.movieId)
    if (movie.status === 'upcoming') {
      throw AppException.unprocessable(
        'Aún no puedes reseñar una película sin estrenar.',
        'NOT_RELEASED'
      )
    }
    const userId = auth.getUserOrFail().id
    if (await Review.query().where({ userId, movieId: movie.id }).first()) {
      throw AppException.conflict(
        'Ya reseñaste esta película. Puedes editar tu reseña.',
        'REVIEW_EXISTS'
      )
    }
    const review = await Review.create({
      userId,
      movieId: movie.id,
      rating: data.rating,
      comment: data.comment,
    })
    await recomputeRating(movie.id)
    return response.created({ data: review })
  }

  private async own(auth: HttpContext['auth'], id: number) {
    const review = await Review.findOrFail(id)
    if (review.userId !== auth.getUserOrFail().id)
      throw AppException.forbidden('Solo puedes modificar tus reseñas.')
    return review
  }

  /** PUT /reviews/:id */
  async update({ auth, params, request }: HttpContext) {
    const review = await this.own(auth, params.id)
    review.merge(await request.validateUsing(updateReviewValidator))
    await review.save()
    await recomputeRating(review.movieId)
    return { data: review }
  }

  /** DELETE /reviews/:id */
  async destroy({ auth, params, response }: HttpContext) {
    const review = await this.own(auth, params.id)
    await review.delete()
    await recomputeRating(review.movieId)
    return response.noContent()
  }
}
