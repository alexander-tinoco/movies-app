import { Exception } from '@adonisjs/core/exceptions'

/**
 * Error de negocio con código estable para el cliente Flutter.
 * Se serializa como { error: { code, message, details } }.
 */
export default class AppException extends Exception {
  constructor(
    message: string,
    public status: number,
    public errorCode: string,
    public details?: unknown
  ) {
    super(message, { status, code: errorCode })
  }

  static notFound(what = 'Recurso') {
    return new AppException(`${what} no encontrado.`, 404, 'NOT_FOUND')
  }

  static conflict(message: string, code = 'CONFLICT', details?: unknown) {
    return new AppException(message, 409, code, details)
  }

  static unprocessable(message: string, code = 'UNPROCESSABLE', details?: unknown) {
    return new AppException(message, 422, code, details)
  }

  static forbidden(message = 'No tienes permiso para realizar esta acción.') {
    return new AppException(message, 403, 'FORBIDDEN')
  }
}
