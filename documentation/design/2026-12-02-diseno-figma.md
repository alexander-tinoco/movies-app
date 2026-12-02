# MOVIES APP — Diseño en Figma (estilo Apple, vidrio y neutros)

Fecha: 2026-12-02 · Materia: Desarrollo para Dispositivos Inteligentes, Unidad III

## Intención
El usuario quiere que toda la app tenga el lenguaje visual de Apple: interfaz limpia, vidrio translúcido (Liquid Glass), colores neutros y tipografía grande. Sus referencias son las páginas de producto de Mac mini y AirPods Pro: fondo gris muy claro, tipografía display enorme, productos con sombras suaves y mosaicos de esquinas redondeadas.
El diseño sirve como entregable de la Actividad 01 (prototipos en Figma más identidad) y como guía para construir la app en Flutter.

## Objetivos
- Identidad original del equipo: nombre, logo, colores y tipografía (requisito 1).
- Sistema de diseño en Figma: tokens, materiales y componentes reutilizables.
- Las 14 pantallas mínimas del documento, con estados de carga, vacío y error donde aplique.
- Prototipo navegable con el flujo principal: login → cartelera → detalle → horarios → asientos → boleto.
- Pantalla del PLUS propuesto.

## No es parte de esto
- Código de Flutter o del backend (eso viene después).
- Modo oscuro completo. Solo se usa en el detalle de película y en el boleto, donde funciona bien sobre los pósters.

## Lo que no debe pasar
- Usar el logo, el nombre o los productos de Apple, o copiar páginas de apple.com. Se toma el estilo, no la marca.
- Poner vidrio en todo. Como dice la guía de Apple, el vidrio va solo en los controles flotantes (tab bar, nav bar, botones flotantes y hojas). El contenido va sobre fondos lisos.
- Un mockup estático que no se pueda pasar a Flutter. Cada efecto debe poder hacerse con `BackdropFilter`.

## Enfoques considerados
1. **Figma con sistema de diseño y prototipo (elegido por el usuario).** Cumple tal cual la Actividad 01 y luego se puede inspeccionar para programar.
2. Prototipo en HTML: más rápido, pero no es Figma.
3. Diseñar directamente en el tema de Flutter: se salta la entrega de prototipos.

## Identidad (propuesta, se puede cambiar)
- **Nombre:** *Prism*. Hace referencia a la luz que atraviesa el vidrio y a la proyección de cine.
- **Logo:** un cuadro de esquinas redondeadas tipo squircle, de vidrio esmerilado, con un triángulo de "play" con caras como de prisma en grafito. Tiene una versión monocromática.
- **Colores:**
  | Token | Valor | Uso |
  |---|---|---|
  | bg | #F5F5F7 | fondo de la app |
  | surface | #FFFFFF | tarjetas |
  | label | #1D1D1F | texto principal |
  | label-2 | #6E6E73 | texto secundario |
  | separator | #D2D2D7 | divisores |
  | graphite | #2C2C2E | botones principales y modo oscuro |
  | accent | #8E7CFF (lavanda prisma) | acción, enlaces y estado seleccionado. Es el único color con saturación |
  | success / error | #34C759 / #FF3B30 | estados |
- **Tipografía:** *Inter*, que es gratis y funciona en Android. SF Pro solo se puede usar con licencia en plataformas Apple. Escala: Display 48/52 Bold, Title 28 Semibold, Headline 17 Semibold, Body 17 Regular, Caption 13. El espaciado entre letras es negativo en los títulos.
- **Forma:** radios de 12, 20 y 28 px y de 44 px en la tab bar; cuadrícula base de 8 px; sombras suaves y grandes (y=20, blur=60, 8 %).
- **Materiales:** Glass regular (blanco al 60 %, blur de fondo de 30 y borde blanco de 1 px al 50 %) y Glass clear (blanco al 15 %, blur de 20 y capa oscura de 35 % sobre imágenes claras).

## Contenido del archivo de Figma
1. **Portada.**
2. **Fundamentos:** colores, tipografía, espaciado, radios, sombras y materiales.
3. **Componentes:** tab bar flotante de vidrio, nav bar, botones (primario, secundario y de vidrio), chips de género, tarjeta de póster, fila de función, asiento (libre, seleccionado, ocupado y accesible), campo de texto, toast de notificación, skeleton de carga, estado vacío y estado de error.
4. **Pantallas** en iPhone de 393×852:
   1. Bienvenida
   2. Login
   3. Registro
   4. Inicio y cartelera
   5. Catálogo y búsqueda con filtros
   6. Detalle de película
   7. Estrenos con cuenta regresiva
   8. Eventos
   9. Cines y salas
   10. Horarios por fecha
   11. Selección de asientos
   12. Confirmación de reserva
   13. Favoritos
   14. Reseñas
   15. Perfil
   16. Notificaciones
   17. Admin
   18. Pantalla del PLUS
5. **Prototipo:** conexiones del flujo principal.

## PLUS propuesto (lo decide el profesor)
**PLUS 02, boleto QR, diseñado como pase de Wallet:** una tarjeta de vidrio con el póster difuminado de fondo y un QR único. En admin hay una pantalla para validar el boleto, con su estado cuando se rechaza por reutilización.
Alternativa: PLUS 10, accesibilidad avanzada.

## Lo que se deja a quien construya
Los textos de ejemplo y las películas de muestra: se usan pósters de TMDB solo como marcador visual.
