/// URL base de la API. Se cambia al compilar:
///   flutter run --dart-define=API_URL=http://10.0.2.2:3333   (emulador Android)
///   flutter run -d chrome                                     (usa localhost)
const String apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:3333');
