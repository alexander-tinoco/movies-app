// Builds docs/pdf/*.pdf from the Markdown in docs/, following APA 7 (student paper):
// title page, page number top right, Times/Liberation Serif 12 pt, double spacing,
// 2.54 cm margins, APA heading levels, numbered tables and figures, and a reference list.
//
// Usage: npm install && npm run build   (needs Google Chrome or Chromium on PATH)

import { execFileSync } from 'node:child_process'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'
import { Marked } from 'marked'

const here = dirname(fileURLToPath(import.meta.url))
const root = resolve(here, '../..')
const docs = join(root, 'docs')
const out = join(docs, 'pdf')
const work = join(here, '.build')
mkdirSync(out, { recursive: true })
mkdirSync(work, { recursive: true })

const chrome = ['google-chrome', 'chromium', 'chromium-browser'].find((bin) => {
  try {
    execFileSync('which', [bin], { stdio: 'ignore' })
    return true
  } catch {
    return false
  }
})
if (!chrome) throw new Error('Google Chrome or Chromium is required to print the PDFs.')

// ── Front matter shared by every document ─────────────────────────────
const DATE = '2 de diciembre de 2026'
const TITLE_PAGE = {
  authors: 'Alexander Tinoco Sanchez, Jose Luis Guzman Perez, Ricardo Rodriguez Alarcon y Bruno Sebastian Diaz Galvan',
  affiliation: 'Tecnologías de la Información, Área Desarrollo de Software, Universidad Tecnológica de Durango',
  course: 'Desarrollo para Dispositivos Inteligentes, Grupo 10°A',
  instructor: 'Luis Angel Martínez Vargas',
  date: DATE,
}

const RETRIEVED = `Recuperado el ${DATE}, de`
const REFS = {
  adonis: `AdonisJS. (2026). <i>AdonisJS documentation</i> (Versión 6). ${RETRIEVED} https://docs.adonisjs.com/`,
  apa: 'American Psychological Association. (2020). <i>Publication manual of the American Psychological Association</i> (7.ª ed.). https://doi.org/10.1037/0000165-000',
  fielding:
    'Fielding, R. T. (2000). <i>Architectural styles and the design of network-based software architectures</i> [Tesis doctoral, University of California, Irvine]. https://ics.uci.edu/~fielding/pubs/dissertation/top.htm',
  flutter: `Google. (2026). <i>Flutter documentation</i>. ${RETRIEVED} https://docs.flutter.dev/`,
  hmac: 'Krawczyk, H., Bellare, M. y Canetti, R. (1997). <i>HMAC: Keyed-hashing for message authentication</i> (RFC 2104). Internet Engineering Task Force. https://doi.org/10.17487/RFC2104',
  mysql: `Oracle Corporation. (2026). <i>MySQL 8.0 reference manual</i>. ${RETRIEVED} https://dev.mysql.com/doc/refman/8.0/en/`,
  tmdb: `The Movie Database. (2026). <i>Getting started</i> [Documentación de la API]. ${RETRIEVED} https://developer.themoviedb.org/docs/getting-started`,
  vine: `VineJS. (2026). <i>VineJS documentation</i>. ${RETRIEVED} https://vinejs.dev/docs/introduction`,
}

// ── Documents ─────────────────────────────────────────────────────────
const DOCS = [
  {
    file: 'requirements.md',
    pdf: '01-requisitos.pdf',
    title: 'Prism: cumplimiento de los requisitos del proyecto MOVIES APP',
    intro: [
      'Este documento relaciona cada requisito del proyecto final de la Unidad III con la parte del sistema que lo cumple. Prism está formado por una aplicación móvil hecha con Flutter (Google, 2026), una API REST construida con AdonisJS 6 (AdonisJS, 2026) y una base de datos MySQL 8 (Oracle Corporation, 2026). La información de las películas proviene de la API de The Movie Database ([TMDB], 2026).',
      'Para cada requisito se indica la ruta de la API, la pantalla o el archivo donde puede verificarse. Al final se describen las pruebas automatizadas y la integración continua que comprueban ese cumplimiento en cada cambio.',
    ],
    refs: ['adonis', 'flutter', 'mysql', 'tmdb'],
  },
  {
    file: 'architecture.md',
    pdf: '02-arquitectura.pdf',
    title: 'Prism: arquitectura y flujos del sistema',
    intro: [
      'Prism sigue una arquitectura cliente-servidor. La aplicación Flutter (Google, 2026) solo se comunica con una API que sigue el estilo arquitectónico REST (Fielding, 2000): cada recurso tiene una URL, las operaciones usan los verbos de HTTP y las respuestas son JSON sin estado de sesión en el servidor. La API, construida con AdonisJS (AdonisJS, 2026), es la única que accede a la base de datos y a The Movie Database ([TMDB], 2026).',
      'Este documento presenta la arquitectura general y los cuatro flujos críticos del sistema: la sincronización del catálogo con TMDB, la reserva de asientos sin doble venta, el boleto digital con QR firmado mediante HMAC (Krawczyk et al., 1997) y la navegación de la aplicación.',
    ],
    refs: ['adonis', 'fielding', 'flutter', 'hmac', 'tmdb'],
  },
  {
    file: 'database.md',
    pdf: '03-base-de-datos.pdf',
    title: 'Prism: diseño de la base de datos',
    intro: [
      'El modelo relacional de Prism se implementó en MySQL 8 (Oracle Corporation, 2026) mediante migraciones versionadas de Lucid, el ORM de AdonisJS (AdonisJS, 2026). Las reglas que no deben depender del código de la aplicación, como la unicidad de un asiento por función o el rango de las calificaciones, se expresan como restricciones de la propia base de datos.',
      'Las películas y los géneros guardan el identificador de The Movie Database ([TMDB], 2026), lo que permite volver a sincronizarlos sin duplicar registros. El documento incluye el diagrama entidad-relación, las reglas de integridad, el diccionario de datos y los índices.',
    ],
    refs: ['adonis', 'mysql', 'tmdb'],
  },
  {
    file: 'api/endpoints.md',
    pdf: '04-api-rest.pdf',
    title: 'Prism: referencia de la API REST',
    intro: [
      'La API de Prism sigue los principios REST (Fielding, 2000) y está construida con AdonisJS 6 (AdonisJS, 2026). Todas las entradas se validan con VineJS (VineJS, 2026) antes de llegar a los controladores, y todos los errores comparten el mismo formato para que el cliente los muestre sin casos especiales.',
      'Las rutas de administración incluyen la búsqueda, la importación y la sincronización con The Movie Database ([TMDB], 2026). La clave de TMDB permanece en el servidor y nunca se envía a la aplicación.',
    ],
    refs: ['adonis', 'fielding', 'tmdb', 'vine'],
  },
  {
    file: 'user-manual.md',
    pdf: '05-manual-de-usuario.pdf',
    title: 'Prism: manual de usuario',
    intro: [
      'Este manual explica cómo usar Prism desde el punto de vista del público y del personal administrador. Las capturas corresponden a la versión web de la aplicación, que se construye con Flutter (Google, 2026) a partir del mismo código que las versiones para Android e iOS.',
      'Los datos de las películas provienen de The Movie Database ([TMDB], 2026). Las cuentas, los cines, las salas y las reservas que aparecen en las capturas son datos de prueba.',
    ],
    refs: ['flutter', 'tmdb'],
  },
]

const REPORT = {
  pdf: '00-documentacion-tecnica-completa.pdf',
  title: 'Prism: aplicación de cartelera de cine con Flutter, AdonisJS, MySQL y TMDB',
  subtitle: 'Documentación técnica del proyecto final MOVIES APP',
  abstract:
    'Prism es una aplicación de cine para Android, iOS y web que permite consultar la cartelera, los próximos estrenos con cuenta regresiva y tráiler, los eventos y los cines, y reservar asientos sobre un mapa en tiempo real. Cada reserva genera un boleto digital con un código QR firmado que el personal valida en la entrada y que solo puede usarse una vez. El sistema se compone de un cliente Flutter, una API REST en AdonisJS 6 y una base de datos MySQL 8; el catálogo, los pósters, los tráileres y el reparto se sincronizan desde la API de The Movie Database. La doble venta de asientos se evita con transacciones, bloqueo de fila e índices únicos, y la reutilización de boletos con una actualización condicional atómica. El proyecto cuenta con 39 pruebas funcionales de la API, análisis estático en ambos proyectos e integración continua. Este documento reúne los requisitos, la arquitectura, la base de datos, la referencia de la API y el manual de usuario.',
  keywords: 'Flutter, AdonisJS, MySQL, API REST, TMDB, reserva de asientos, código QR',
  intro: [
    'El proyecto final de la Unidad III de Desarrollo para Dispositivos Inteligentes pide una aplicación de cine completa: cartelera, estrenos, eventos, cines, horarios, selección de asientos, reservas, cuentas de usuario y un panel de administración, conectados a una API propia. Prism cumple esos requisitos con una aplicación Flutter (Google, 2026), una API REST (Fielding, 2000) construida con AdonisJS (AdonisJS, 2026) y una base de datos MySQL (Oracle Corporation, 2026).',
    'Para que el catálogo sea real y esté al día, la API obtiene películas, géneros, pósters, tráileres, reparto y fechas de estreno de The Movie Database ([TMDB], 2026) y los guarda en la base de datos local. Como mejora adicional (PLUS 02), cada reserva emite un boleto digital con un código QR firmado con HMAC (Krawczyk et al., 1997).',
    'El documento se organiza en cinco partes: el cumplimiento de los requisitos, la arquitectura y los flujos, el diseño de la base de datos, la referencia de la API y el manual de usuario. Cierra con las conclusiones y las referencias.',
  ],
  conclusions: [
    'Prism cumple los veinte requisitos del proyecto y la mejora PLUS 02. Las decisiones con más peso fueron llevar las reglas críticas a la base de datos y a transacciones, en lugar de confiar solo en la interfaz, y mantener la clave de TMDB exclusivamente en el servidor.',
    'La doble venta de asientos y la reutilización de boletos, que son los riesgos principales de una aplicación de este tipo, están cubiertas por pruebas automatizadas que simulan peticiones simultáneas. La integración continua ejecuta esas pruebas, el análisis estático y la compilación web en cada cambio, lo que deja el proyecto listo para evolucionar sin perder lo que ya funciona.',
  ],
  refs: ['adonis', 'apa', 'fielding', 'flutter', 'hmac', 'mysql', 'tmdb', 'vine'],
}

// ── Markdown → APA HTML ───────────────────────────────────────────────
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
const firstTmdb = (html) => {
  // APA: the first citation spells out the group author with its abbreviation; later ones use TMDB.
  let seen = false
  return html.replace(/\(\[TMDB\], 2026\)/g, () => {
    const r = seen ? '(TMDB, 2026)' : '(The Movie Database [TMDB], 2026)'
    seen = true
    return r
  })
}

function mdToHtml(md, { baseDir, shift = 0, fallback = '' }) {
  md = md.replace(/^# .*\n+/, '') // the document title goes on the title page
  // Rows of <img> tags become one figure with every screenshot side by side.
  md = md.replace(/^((?:<img [^>]+>\s*)+)$/gm, (block) => {
    const imgs = [...block.matchAll(/<img src="([^"]+)"[^>]*>/g)].map(
      (m) => `<img src="${pathToFileURL(resolve(baseDir, m[1])).href}" alt="">`,
    )
    return `<figure class="fig shots"><p class="cap-num">Figura #</p><p class="cap-title">@@TITLE@@</p><div class="row">${imgs.join('')}</div></figure>\n`
  })
  const marked = new Marked({
    gfm: true,
    renderer: {
      code({ text, lang }) {
        if (lang === 'mermaid') {
          return `<figure class="fig"><p class="cap-num">Figura #</p><p class="cap-title">@@TITLE@@</p><pre class="mermaid">${esc(text)}</pre></figure>\n`
        }
        return `<pre class="code"><code>${esc(text)}</code></pre>\n`
      },
      heading({ tokens, depth }) {
        const level = Math.min(depth + shift, 5)
        return `<h${level}>${this.parser.parseInline(tokens)}</h${level}>\n`
      },
    },
  })
  let html = marked.parse(md)

  // Captions take the text of the closest heading above them; numbering follows document order.
  let heading = fallback
  const used = new Map()
  const title = (kind) => {
    const base = heading.replace(/^\d+\.\s*/, '')
    const key = `${kind}:${base}`
    const n = (used.get(key) ?? 0) + 1
    used.set(key, n)
    const label = kind === 'shots' ? `Pantallas: ${base}` : base
    return n > 1 ? `${label} (parte ${n})` : label
  }
  html = html.replace(
    /<h([2-5])>([\s\S]*?)<\/h\1>|<figure class="fig shots">([\s\S]*?)@@TITLE@@|<figure class="fig">([\s\S]*?)@@TITLE@@|<table>/g,
    (m, _l, h, shots, fig) => {
      if (h !== undefined) {
        heading = h.replace(/<[^>]+>/g, '')
        return m
      }
      if (shots !== undefined) return `<figure class="fig shots">${shots}${title('shots')}`
      if (fig !== undefined) return `<figure class="fig">${fig}${title('fig')}`
      return `<div class="tab"><p class="cap-num">Tabla #</p><p class="cap-title">${title('tab')}</p><table>`
    },
  )
  html = html.replace(/(<table>[\s\S]*?<\/table>)/g, '$1</div>')
  return html
}

const number = (html) => {
  let f = 0
  let t = 0
  return html.replace(/Figura #/g, () => `Figura ${++f}`).replace(/Tabla #/g, () => `Tabla ${++t}`)
}

// ── Page shell ────────────────────────────────────────────────────────
const mermaidSrc = pathToFileURL(join(here, 'node_modules/mermaid/dist/mermaid.min.js')).href
const CSS = `
@page { size: Letter; margin: 2.54cm;
  @top-right { content: counter(page); font: 12pt 'Times New Roman', 'Liberation Serif', serif; } }
* { box-sizing: border-box; }
html { font: 12pt/2 'Times New Roman', 'Liberation Serif', serif; color: #000; }
body { margin: 0; }
p { margin: 0; text-indent: 1.27cm; }
.title-page { height: 22cm; text-align: center; padding-top: 3.5cm; break-after: page; }
.title-page p { text-indent: 0; }
.title-page .t { font-weight: bold; margin-bottom: 2em; }
.paper-title { text-align: center; font-weight: bold; text-indent: 0; }
h2, h3, h4, h5 { font-size: 12pt; margin: 0; break-after: avoid; }
h2 { text-align: center; font-weight: bold; }
h3 { text-align: left; font-weight: bold; }
h4 { text-align: left; font-weight: bold; font-style: italic; }
h5 { text-align: left; font-weight: bold; text-indent: 1.27cm; }
.new-page { break-before: page; }
ul, ol { margin: 0; padding-left: 1.27cm; }
li p { text-indent: 0; }
code { font: 10pt/1.4 'DejaVu Sans Mono', 'Liberation Mono', monospace; }
pre.code { font: 9pt/1.35 'DejaVu Sans Mono', monospace; background: #f6f6f6; border: 1px solid #ddd;
  padding: 8px 10px; margin: 6px 0 12px; white-space: pre-wrap; word-break: break-word; break-inside: avoid; }
pre.code code { font: inherit; }
.cap-num { font-weight: bold; text-indent: 0; margin-top: 12px; break-after: avoid; }
.cap-title { font-style: italic; text-indent: 0; line-height: 1.6; margin-bottom: 4px; break-after: avoid; }
.tab thead, .tab tbody tr:first-child { break-before: avoid; }
.tab { margin: 0 0 14px; }
table { border-collapse: collapse; width: 100%; font: 10pt/1.35 'Times New Roman', 'Liberation Serif', serif;
  border-top: 1.5px solid #000; border-bottom: 1.5px solid #000; }
thead { display: table-header-group; }
th { text-align: left; border-bottom: 1px solid #000; padding: 5px 6px; vertical-align: bottom; }
td { padding: 4px 6px; vertical-align: top; }
tr { break-inside: avoid; }
td code, th code { font-size: 8.5pt; word-break: break-word; }
figure { margin: 0 0 14px; break-inside: avoid; }
figure pre.mermaid { margin: 0; text-align: center; line-height: 1.2; }
figure svg { max-width: 100% !important; max-height: 19cm; height: auto; }
.shots .row { display: flex; gap: 10px; justify-content: center; flex-wrap: wrap; }
.shots img { width: 4.6cm; border: 1px solid #ccc; border-radius: 6px; }
.refs p { text-indent: -1.27cm; padding-left: 1.27cm; word-break: break-word; }
.abstract p.first { text-indent: 0; }
.keywords { text-indent: 1.27cm; }
.toc p { text-indent: 0; display: flex; }
.toc p .dots { flex: 1; border-bottom: 1px dotted #000; margin: 0 6px 0.55em; }
.toc p.sub { padding-left: 1.27cm; }
`

function page({ title, body }) {
  return `<!doctype html><html lang="es"><head><meta charset="utf-8"><title>${esc(title)}</title>
<style>${CSS}</style></head><body>${body}
<script src="${mermaidSrc}"></script>
<script>
  mermaid.initialize({ startOnLoad: false, theme: 'neutral', securityLevel: 'loose',
    fontFamily: 'Liberation Sans, Arial, sans-serif', flowchart: { useMaxWidth: true }, er: { useMaxWidth: true },
    sequence: { useMaxWidth: true } });
  mermaid.run({ querySelector: 'pre.mermaid' }).then(() => { document.body.dataset.ready = '1' });
</script></body></html>`
}

const titlePage = (title, subtitle) => `<section class="title-page">
<p class="t">${esc(title)}${subtitle ? `<br>${esc(subtitle)}` : ''}</p>
<p>${TITLE_PAGE.authors}</p>
<p>${TITLE_PAGE.affiliation}</p>
<p>${TITLE_PAGE.course}</p>
<p>${TITLE_PAGE.instructor}</p>
<p>${TITLE_PAGE.date}</p>
</section>`

const references = (keys) =>
  `<section class="new-page refs"><h2>Referencias</h2>${keys
    .map((k) => REFS[k])
    .sort((a, b) => a.localeCompare(b, 'es'))
    .map((r) => `<p>${r}</p>`)
    .join('')}</section>`

const paras = (list) => list.map((p) => `<p>${p}</p>`).join('')

function print(html, pdfName) {
  const htmlPath = join(work, pdfName.replace(/\.pdf$/, '.html'))
  writeFileSync(htmlPath, html)
  const pdfPath = join(out, pdfName)
  execFileSync(
    chrome,
    [
      '--headless=new',
      '--disable-gpu',
      '--no-pdf-header-footer',
      '--allow-file-access-from-files',
      '--virtual-time-budget=30000',
      `--print-to-pdf=${pdfPath}`,
      pathToFileURL(htmlPath).href,
    ],
    { stdio: 'ignore' },
  )
  if (!existsSync(pdfPath)) throw new Error(`Chrome did not write ${pdfPath}`)
  return pdfPath
}

// ── Individual documents ──────────────────────────────────────────────
for (const d of DOCS) {
  const src = join(docs, d.file)
  const content = mdToHtml(readFileSync(src, 'utf8'), { baseDir: dirname(src), fallback: d.title.replace(/^Prism: /, '') })
  const body = number(
    firstTmdb(
      `${titlePage(d.title)}<p class="paper-title">${esc(d.title)}</p>${paras(d.intro)}${content}${references(d.refs)}`,
    ),
  )
  console.log('✓', print(page({ title: d.title, body }), d.pdf))
}

// ── Complete report with a table of contents (two passes for page numbers) ──
const parts = DOCS.map((d) => {
  const src = join(docs, d.file)
  const name = d.title.replace(/^Prism: /, '')
  const cap = name.charAt(0).toUpperCase() + name.slice(1)
  return { name: cap, html: paras(d.intro.slice(1)) + mdToHtml(readFileSync(src, 'utf8'), { baseDir: dirname(src), shift: 1, fallback: cap }) }
})
const sections = [
  { name: 'Introducción', html: paras(REPORT.intro) },
  ...parts,
  { name: 'Conclusiones', html: paras(REPORT.conclusions) },
]

async function buildReport(pages) {
  const toc = `<section class="new-page toc"><h2>Índice</h2>${[...sections.map((s) => s.name), 'Referencias']
    .map((n, i) => `<p><span>${esc(n)}</span><span class="dots"></span><span>${pages?.[i] ?? '00'}</span></p>`)
    .join('')}</section>`
  const abstract = `<section class="new-page abstract"><h2>Resumen</h2><p class="first">${REPORT.abstract}</p>
<p class="keywords"><i>Palabras clave:</i> ${REPORT.keywords}</p></section>`
  const body = sections
    .map((s, i) =>
      i === 0
        ? `<section class="new-page"><p class="paper-title">${esc(REPORT.title)}</p><h2>${s.name}</h2>${s.html}</section>`
        : `<section class="new-page"><h2>${esc(s.name)}</h2>${s.html}</section>`,
    )
    .join('')
  const html = number(
    firstTmdb(`${titlePage(REPORT.title, REPORT.subtitle)}${abstract}${toc}${body}${references(REPORT.refs)}`),
  )
  return print(page({ title: REPORT.title, body: html }), REPORT.pdf)
}

let pdf = await buildReport(null)
// Find the page where each section heading starts, then print again with the real numbers.
const found = JSON.parse(
  execFileSync(
    'python3',
    [
      '-c',
      `import json,sys
from pypdf import PdfReader
names=json.loads(sys.argv[2]); r=PdfReader(sys.argv[1]); res=[]
start=3
for n in names:
    hit=None
    for i in range(start,len(r.pages)):
        lines=[l.strip() for l in (r.pages[i].extract_text() or '').splitlines()]
        if n in lines[:4]:
            hit=i+1; start=i; break
    res.append(hit)
print(json.dumps(res))`,
      pdf,
      JSON.stringify([...sections.map((s) => s.name), 'Referencias']),
    ],
    { encoding: 'utf8' },
  ),
)
pdf = await buildReport(found.map((p) => p ?? ''))
console.log('✓', pdf, 'toc pages:', found.join(', '))
