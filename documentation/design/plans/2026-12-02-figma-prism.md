# Prism (MOVIES APP) — Plan del archivo de Figma

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Un archivo de Figma con fundamentos, componentes, 18 pantallas de iPhone y el prototipo del flujo principal de Prism, al estilo Apple: vidrio y colores neutros.

**Architecture:** Un solo archivo de Figma creado con el MCP oficial (`create_new_file` → `create_session` → `use_figma`). Primero se crean variables y estilos; los componentes los usan, y las pantallas solo usan instancias de componentes. La verificación de cada tarea se hace con `get_screenshot`.

**Tech Stack:** Figma MCP (use_figma Plugin API), fuente Inter, pósters de TMDB como marcador visual.

**Spec:** `movies-app/documentation/design/2026-12-02-diseno-figma.md`

## Global Constraints
- Prohibido usar el logo o el nombre de Apple, o imágenes de sus productos.
- Fuente: Inter. Escala: Display 48/52 Bold, Title 28 Semibold, Headline 17 Semibold, Body 17 Regular, Caption 13. Letter-spacing negativo en Display y Title.
- Colores: bg #F5F5F7, surface #FFFFFF, label #1D1D1F, label-2 #6E6E73, separator #D2D2D7, graphite #2C2C2E, accent #8E7CFF, success #34C759, error #FF3B30.
- Radios: 12/20/28 y 44 (tab bar). Cuadrícula de 8 px. Sombra: y=20, blur=60, 8 %.
- Glass regular: blanco al 60 %, background blur de 30 y borde interior blanco de 1 px al 50 %. Glass clear: blanco al 15 %, blur de 20 y dim negro de 35 % sobre imágenes claras.
- Vidrio solo en controles flotantes. Frame de iPhone de 393×852. Textos en español.
- Modo claro, excepto Detalle de película y Boleto (oscuro sobre póster).

## Review Focus
1. Contraste del texto sobre vidrio clear encima de pósters claros: cada pantalla con vidrio sobre imagen debe llevar el dim del 35 % (se revisa con screenshot en las tareas 4 y 5).
2. Títulos de película largos (más de 40 caracteres) en la tarjeta de póster: deben recortarse a 2 líneas con "…". La variante "título largo" va en la tarea 3.
3. Estados vacío y error: Favoritos vacío, Búsqueda sin resultados y Error de red deben tener frames propios (tareas 4 y 5).
4. Asiento ocupado contra asiento seleccionado: deben distinguirse sin depender del color (ícono o patrón). Va en la variante de asiento de la tarea 3.
5. Boleto ya usado: la pantalla de admin debe mostrar el estado de rechazo (tarea 6).

---

### Task 1: Archivo, variables y estilos
- [ ] Crear el archivo "Prism — MOVIES APP" y abrir la sesión.
- [ ] Crear las páginas: Portada, Fundamentos, Componentes, Pantallas y Prototipo.
- [ ] Crear la colección de variables de color "Prism" con los 9 tokens, más los radios y el espaciado como variables numéricas.
- [ ] Crear los estilos de texto de la escala y los estilos de efecto Glass/Regular, Glass/Clear y Shadow/Soft.
- [ ] Hacer la lámina visual de Fundamentos y verificar con `get_screenshot`. Debe verse la paleta, la escala tipográfica y muestras de vidrio sobre un póster.

### Task 2: Logo y Portada
- [ ] Logo: squircle de 120 px con Glass/Regular, sombra suave y un triángulo de play facetado en graphite. Crear el componente "Logo" con variantes color y mono.
- [ ] Portada: estilo de la referencia de Mac mini. Fondo #F5F5F7 con mosaicos fantasma, el título "Prism." en Display y el lema "Cine, sin ruido."
- [ ] Verificar con screenshot.

### Task 3: Componentes
- [ ] TabBar (cápsula de vidrio flotante con 5 tabs: Inicio, Buscar, Boletos, Favoritos, Perfil; variante del tab activo en accent).
- [ ] NavBar (título grande y versión compacta en vidrio).
- [ ] Button (Primario graphite, Secundario surface, Glass, Destructivo).
- [ ] Chip de género (default y seleccionado).
- [ ] PosterCard (normal y título largo con 2 líneas y "…").
- [ ] ShowtimeRow.
- [ ] Seat (libre, seleccionado, ocupado con ✕, accesible con ícono).
- [ ] TextField (normal, foco, error).
- [ ] Toast.
- [ ] Skeleton.
- [ ] EmptyState.
- [ ] ErrorState.
- [ ] Verificar la página de componentes con screenshot.

### Task 4: Pantallas 1–9
Bienvenida, Login, Registro, Inicio/Cartelera, Catálogo y búsqueda (más el estado sin resultados), Detalle (oscuro), Estrenos con cuenta regresiva, Eventos y Cines/salas. Inicio también lleva su variante Skeleton. Verificar cada grupo con screenshot.

### Task 5: Pantallas 10–16
Horarios por fecha, Selección de asientos, Confirmación, Favoritos (más el estado vacío), Reseñas, Perfil y Notificaciones, más el frame de Error de red. Verificar con screenshot.

### Task 6: Admin y PLUS
Admin (estadísticas y lista de películas, eventos, funciones y salas). PLUS: Boleto estilo Wallet (oscuro, póster difuminado y QR) y Validación admin con los estados Válido y Ya usado/rechazado. Verificar con screenshot.

### Task 7: Prototipo
Conectar el flujo Bienvenida → Login → Inicio → Detalle → Horarios → Asientos → Confirmación → Boleto, más los tabs de la TabBar. Verificar con screenshot que las pantallas finales estén alineadas en la página Pantallas y entregar el enlace del archivo.
