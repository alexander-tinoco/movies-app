/*
| Mensajes de validación en español para todas las reglas de VineJS.
*/
import vine, { SimpleMessagesProvider } from '@vinejs/vine'

vine.messagesProvider = new SimpleMessagesProvider(
  {
    'required': 'El campo {{ field }} es obligatorio.',
    'string': 'El campo {{ field }} debe ser texto.',
    'number': 'El campo {{ field }} debe ser un número.',
    'boolean': 'El campo {{ field }} debe ser verdadero o falso.',
    'array': 'El campo {{ field }} debe ser una lista.',
    'object': 'El campo {{ field }} debe ser un objeto.',
    'email': 'Escribe un correo válido.',
    'url': 'El campo {{ field }} debe ser una URL válida.',
    'date': 'El campo {{ field }} debe ser una fecha válida.',
    'enum': 'El valor de {{ field }} no es válido.',
    'regex': 'El formato de {{ field }} no es válido.',
    'minLength': 'El campo {{ field }} debe tener al menos {{ min }} caracteres.',
    'maxLength': 'El campo {{ field }} no puede tener más de {{ max }} caracteres.',
    'array.minLength': 'Selecciona al menos {{ min }} elemento(s) en {{ field }}.',
    'array.maxLength': 'Puedes seleccionar como máximo {{ max }} elemento(s) en {{ field }}.',
    'distinct': 'El campo {{ field }} tiene valores repetidos.',
    'min': 'El campo {{ field }} debe ser al menos {{ min }}.',
    'max': 'El campo {{ field }} no puede ser mayor que {{ max }}.',
    'positive': 'El campo {{ field }} debe ser positivo.',
    'withoutDecimals': 'El campo {{ field }} debe ser un número entero.',
    'database.unique': 'El valor de {{ field }} ya está registrado.',
    'afterOrEqual': 'La fecha de {{ field }} no puede estar en el pasado.',
    'afterField': 'La fecha de {{ field }} debe ser posterior a {{ otherField }}.',
    'password.regex': 'La contraseña necesita al menos una mayúscula y un número.',
    'email.database.unique': 'Ese correo ya está registrado.',
    'seatIds.maxLength': 'Puedes reservar como máximo 8 asientos.',
    'seatIds.minLength': 'Selecciona al menos un asiento.',
  },
  {
    fullName: 'nombre',
    email: 'correo',
    password: 'contraseña',
    rating: 'calificación',
    comment: 'comentario',
    seatIds: 'asientos',
    startsAt: 'inicio',
    endsAt: 'fin',
    title: 'título',
  }
)
