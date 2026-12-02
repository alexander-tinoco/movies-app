import { configApp } from '@adonisjs/eslint-config'

export default configApp({
  rules: {
    // `(await api.get(...)).body()` es el estilo usado en controladores y pruebas.
    '@unicorn/no-await-expression-member': 'off',
  },
})
