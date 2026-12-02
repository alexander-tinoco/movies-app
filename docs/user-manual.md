# Manual de usuario: Prism

## 1. Entrar a la app
1. Al abrir Prism ves la **Bienvenida**. Toca **Crear cuenta** o **Ya tengo cuenta**.
2. Para registrarte pon tu nombre, tu correo y una contraseña de al menos 8 caracteres con una mayúscula y un número. Si quieres, elige tus géneros favoritos.
3. Si algún dato está mal, el campo se marca en rojo con el motivo.

<img src="screenshots/01-welcome.jpg" width="220"> <img src="evidence/02-login.jpg" width="220">

## 2. Inicio
- **En cartelera**: películas disponibles. Los chips de género de arriba filtran la lista.
- **Próximamente**: estrenos con los días que faltan. **Ver todo** abre la cuenta regresiva en vivo y el tráiler.
- **Eventos**: festivales, preestrenos, maratones y funciones especiales.
- **Cines y salas**: mapa simulado con la distancia a cada cine, sus salas y formatos.
- La **campana** muestra cuántos avisos tienes sin leer.

<img src="screenshots/02-home.jpg" width="220"> <img src="screenshots/05-coming-soon.jpg" width="220"> <img src="evidence/11-cines.jpg" width="220">

## 3. Buscar
Escribe parte del título. Con el botón de filtros eliges el año de estreno y el orden (popularidad, calificación, estreno o título), y con los chips filtras por género. Si no hay resultados, la app te lo indica.

<img src="screenshots/06-search.jpg" width="220">

## 4. Detalle de película
Muestra la sinopsis, la clasificación mexicana, la duración, los géneros, el director, el reparto con fotos, la calificación de TMDB y el promedio de las reseñas de Prism. Desde aquí puedes:
- Tocar el **corazón** para guardarla en Favoritos.
- **Ver tráiler**.
- **Escribir reseña** (de 1 a 5 estrellas y un comentario). Solo se permite una por película, y puedes editarla o eliminarla.
- **Comprar boletos**.

<img src="screenshots/03-movie-detail.jpg" width="220"> <img src="screenshots/04-cast.jpg" width="220">

## 5. Reservar
1. Elige el **día**. Las funciones aparecen agrupadas por cine, con formato, idioma, lugares libres y precio.
2. Elige tus **asientos**, hasta 8. Los ocupados tienen una ✕, los accesibles un ícono de silla de ruedas, y los que eliges se marcan con ✓ en lavanda. Abajo ves el total.
3. Toca **Confirmar reserva**. Si alguien ganó un asiento un segundo antes, la app te avisa, lo marca en rojo y actualiza el mapa.
4. En la **Confirmación** ves el código de la reserva. Toca **Ver mi boleto**.

<img src="screenshots/07-showtimes.jpg" width="220"> <img src="screenshots/08-seat-map.jpg" width="220"> <img src="evidence/07-confirmacion.jpg" width="220">

## 6. Boleto digital (PLUS)
En la pestaña **Boletos** están tus reservas próximas y tu historial. Cada boleto muestra el **QR** que se presenta en la entrada. Después de usarse aparece como *USADO*, y si cancelas la reserva aparece como *ANULADO*. Puedes cancelar una reserva activa: los asientos se liberan.

<img src="screenshots/09-my-tickets.jpg" width="220"> <img src="screenshots/10-qr-ticket.jpg" width="220">

## 7. Favoritos, perfil y avisos
- **Favoritos**: tus películas guardadas. Si no tienes ninguna, verás un mensaje que te invita a agregar una.
- **Perfil**: puedes editar tu nombre, ver tus estadísticas, activar o desactivar los avisos de estrenos, eventos y promociones, elegir tu cine preferido y tus géneros, y cerrar sesión.
- **Notificaciones**: avisos de nuevas reservas, estrenos y eventos. Al tocar uno se marca como leído y te lleva al boleto o a la película.

## 8. Administración (solo cuentas de administrador)
Desde **Perfil → Panel de administración**:
- Ves los **KPIs** (reservas, ingresos simulados, películas, funciones y usuarios), la gráfica de reservas de 7 días y el resumen de escaneos.
- En las pestañas **Películas**, **Eventos**, **Funciones** y **Salas**, el botón **+** agrega, al tocar una fila se edita y el ícono de basura la elimina. La API impide empalmar funciones en la misma sala, borrar funciones que ya tienen boletos y borrar salas con funciones.
- **Sincronizar TMDB** actualiza en un paso la cartelera, los próximos estrenos, los géneros y las funciones de los siguientes 7 días con los datos de The Movie Database. Al terminar, un aviso muestra cuántas películas hay en cartelera, cuántas próximas y cuántas funciones se crearon.
- **Importar** abre un buscador de TMDB: escribe el título, y cada resultado muestra su póster, el año y el botón **Importar**. Las que ya están en el catálogo aparecen con una palomita.
- **Validar boleto**: abre la cámara o pega el contenido del QR. El resultado aparece en verde (**Acceso permitido**) o en rojo (**Boleto ya usado**, **anulado** o **QR no válido**), con los datos del titular y la función.

<img src="screenshots/11-admin-panel.jpg" width="220"> <img src="screenshots/12-tmdb-import.jpg" width="220">
<img src="evidence/14-validacion-valida.jpg" width="220"> <img src="evidence/15-validacion-ya-usado.jpg" width="220">

## 9. Sin conexión
Si la API no responde, cada pantalla muestra **Sin conexión** con el botón **Reintentar**, y tu sesión se conserva.

## 10. Origen de los datos
La información de las películas (títulos, sinopsis, pósters, tráileres, reparto y fechas de estreno) viene de The Movie Database (TMDB). En **Perfil** aparece el aviso: *este producto usa la API de TMDB, pero no está avalado ni certificado por TMDB*.
