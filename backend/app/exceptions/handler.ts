import app from '@adonisjs/core/services/app'
import { HttpContext, ExceptionHandler } from '@adonisjs/core/http'
import { errors as vineErrors } from '@vinejs/vine'
import { errors as authErrors } from '@adonisjs/auth'
import { errors as lucidErrors } from '@adonisjs/lucid'
import { errors as coreErrors } from '@adonisjs/core'
import AppException from '#exceptions/app_exception'

type ErrorBody = { error: { code: string; message: string; details?: unknown } }

/**
 * Manejo consistente de errores: todas las respuestas de error tienen la misma
 * forma, nunca exponen trazas en producción y los errores 5xx se registran.
 */
export default class HttpExceptionHandler extends ExceptionHandler {
  protected debug = !app.inProduction

  async handle(error: unknown, ctx: HttpContext) {
    const send = (status: number, body: ErrorBody) => ctx.response.status(status).send(body)

    if (error instanceof AppException) {
      return send(error.status, {
        error: { code: error.errorCode, message: error.message, details: error.details },
      })
    }
    if (error instanceof vineErrors.E_VALIDATION_ERROR) {
      return send(422, {
        error: {
          code: 'VALIDATION_ERROR',
          message: 'Revisa los datos enviados.',
          details: (error.messages as Array<{ field: string; message: string; rule: string }>).map(
            (m) => ({ field: m.field, message: m.message, rule: m.rule })
          ),
        },
      })
    }
    if (error instanceof authErrors.E_UNAUTHORIZED_ACCESS) {
      return send(401, {
        error: { code: 'UNAUTHORIZED', message: 'Inicia sesión para continuar.' },
      })
    }
    if (error instanceof authErrors.E_INVALID_CREDENTIALS) {
      return send(401, {
        error: { code: 'INVALID_CREDENTIALS', message: 'Correo o contraseña incorrectos.' },
      })
    }
    if (error instanceof lucidErrors.E_ROW_NOT_FOUND) {
      return send(404, { error: { code: 'NOT_FOUND', message: 'Recurso no encontrado.' } })
    }
    if (error instanceof coreErrors.E_ROUTE_NOT_FOUND) {
      return send(404, { error: { code: 'ROUTE_NOT_FOUND', message: 'La ruta no existe.' } })
    }
    const dbCode = (error as { code?: string })?.code
    if (dbCode === 'ER_DUP_ENTRY') {
      return send(409, { error: { code: 'DUPLICATE', message: 'El registro ya existe.' } })
    }
    if (dbCode === 'ER_NO_REFERENCED_ROW_2') {
      return send(422, {
        error: { code: 'INVALID_REFERENCE', message: 'Una referencia no existe.' },
      })
    }

    const status = (error as { status?: number })?.status ?? 500
    if (status < 500) {
      return send(status, {
        error: { code: 'HTTP_ERROR', message: (error as Error)?.message ?? 'Solicitud inválida.' },
      })
    }
    return send(500, {
      error: {
        code: 'SERVER_ERROR',
        message: 'Ocurrió un error en el servidor. Inténtalo de nuevo.',
        details: this.debug ? String((error as Error)?.message ?? error) : undefined,
      },
    })
  }

  async report(error: unknown, ctx: HttpContext) {
    return super.report(error, ctx)
  }
}
