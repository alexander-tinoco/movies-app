# SDD ledger — plan: movies-app/documentation/design/plans/2026-12-02-figma-prism.md

Figma file: https://www.figma.com/design/15zmxIyo4KWU25xrHNgyrk · fileKey 15zmxIyo4KWU25xrHNgyrk · session 457d7d22-e36c-44cf-a0d8-e49dfc26a422
Pages: Portada + Fundamentos 0:1 · Componentes 1:4 · Pantallas 1:5
Collection Prism VariableCollectionId:1:6
Vars: bg 1:7 surface 1:8 label 1:9 label-2 1:10 separator 1:11 graphite 1:12 accent 1:13 success 1:14 error 1:15 · radius sm/md/lg/pill 1:16-1:19 · space xs..xl 1:20-1:24
Text styles: Prism/Display Title Headline Body Callout Caption Overline
Effect styles: Glass/Regular, Glass/Clear, Shadow/Soft

Task 1: Ruling: Figma Starter permite solo 3 páginas — Portada+Fundamentos, Componentes y Pantallas (el prototipo vive en Pantallas) — costo: ninguno funcional.
Task 1: Ruling: Inter sustituye la fuente del producto (decisión del spec, no hay código previo).
Task 1: complete (variables 18, text styles 7, effect styles 3; Fundamentos 2:42 screenshot OK)
Task 2: complete (Logo set 2:14 [Color 2:2, Mono 2:8], Portada 2:15 screenshot OK)
Task 2: Ruling: logo dibujado como SVG geométrico en vez de generate_vector_illustration — geometría exacta del spec, sin créditos IA — costo: bajo.
Task 3: Components — Iconos frame 3:7 (24 icons 3:8..3:88), Button 3:99, Chip 3:104, Seat 3:119, TextField 3:133, TabBar 5:159, NavBar 5:175, PosterCard 5:194, ShowtimeRow 5:195, Toast 5:204, Skeleton 5:213, EmptyState 5:217, ErrorState 5:226; section 5:236
Task 3: Ruling: paints ligados a variable pierden opacity → fondos translúcidos usan color crudo (Destructive 12 %) — costo: ese relleno no sigue al token.
Task 3: Ruling: pósters son películas ficticias con arte en degradado (no TMDB) — evita derechos de imagen y descargas — costo: menos realismo.
Task 3: complete (PosterCard Long title = 2 líneas + “…” verificado por screenshot; Seat con ✓/✕ no solo color)
Task 4: screens — 01 Bienvenida 7:8, 02 Login 7:70, 03 Registro 7:110, 04 Inicio 8:79, 05 Inicio·Cargando 8:209, 06 Búsqueda 8:276, 07 Búsqueda·Sin resultados 8:414, 08 Detalle 8:502, 09 Estrenos 9:395, 10 Eventos 9:556, 11 Cines y salas 9:648
Task 4: Ruling: además de las 9 pantallas, se agregaron Búsqueda sin resultados e Inicio cargando (Review Focus 3) y la NavBar Large lleva acción de campana a Avisos — costo: ninguno.
Task 4: complete (screenshots de las filas 01–03 revisados; campo de búsqueda corregido a FILL)
Task 5: BLOCKED — Figma MCP rate limit (Starter plan, View seat = 20 tool calls/month). The call for 12 Horarios / 13 Asientos / 14 Confirmación was rejected and nothing was created (calls are atomic).
Pending: Task 5 (12–20), Task 6 (Admin, Boleto PLUS, Validación válido/usado), Task 7 (prototype + final review).
To resume: fix the limit (Figma Education plan → 200/day) and re-run the Task 5 script (same preamble; row 4 = booking, row 5 = account).
