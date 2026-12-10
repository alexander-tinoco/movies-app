// Builds UTD-style reports (cover with the university logo, dotted table of contents,
// numbered sections, bordered tables, references) from Markdown in docs/.
//
// Usage: npm run report   (needs Google Chrome or Chromium, and Python 3 with pypdf)

import { execFileSync } from 'node:child_process'
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'
import { Marked } from 'marked'

const here = dirname(fileURLToPath(import.meta.url))
const root = resolve(here, '../..')
const work = join(here, '.build')
mkdirSync(work, { recursive: true })

const COVER = {
  activity: 'FINAL PROJECT – MOVIES APP | THIRD PARTIAL',
  course: 'COURSE: DEVELOPMENT FOR SMART DEVICES',
  team: ['Alexander Tinoco Sanchez', 'Jose Luis Guzman Perez', 'Ricardo Rodriguez Alarcon', 'Bruno Sebastian Diaz Galvan'],
  instructor: 'INSTRUCTOR: ING. LUIS ÁNGEL MARTÍNEZ VARGAS',
  group: 'GROUP: 10°A BIS',
  place: 'VICTORIA DE DURANGO, DGO. DECEMBER 9, 2026',
}

const REPORTS = [{ md: 'docs/testing.md', pdf: 'docs/pdf/06-testing-report.pdf', title: 'FUNCTIONAL TESTING REPORT: PRISM CINEMA APP' }]

const chrome = ['google-chrome', 'chromium', 'chromium-browser'].find((bin) => {
  try {
    execFileSync('which', [bin], { stdio: 'ignore' })
    return true
  } catch {
    return false
  }
})
if (!chrome) throw new Error('Google Chrome or Chromium is required.')

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
const logo = pathToFileURL(join(here, 'utd-logo.png')).href

const CSS = `
@page { size: Letter; margin: 2.54cm; }
html { font: 12pt/1.9 'Liberation Serif', 'Times New Roman', serif; color: #000; }
body { margin: 0; }
p { margin: 0 0 10px; text-align: justify; }
.cover { height: 21.5cm; text-align: center; break-after: page; padding-top: 0.4cm; line-height: 1.35; }
.cover img { width: 7cm; margin-bottom: 1.3cm; }
.cover p { text-align: center; margin: 0 0 14px; }
.cover .uni { font-size: 16pt; font-weight: bold; margin-bottom: 8px; }
.cover .area { font-size: 14pt; font-weight: bold; }
.cover .title { font-size: 14pt; font-weight: bold; }
.cover .b { font-weight: bold; }
.toc { break-after: page; }
.toc h1 { font-size: 15pt; margin: 0 0 6px; }
.toc p { display: flex; margin: 0; font-weight: bold; text-align: left; line-height: 2.1; }
.toc .lead { flex: 1; overflow: hidden; white-space: nowrap; }
.toc .lead::after { content: '${'-'.repeat(200)}'; }
h2 { font-size: 15pt; margin: 22px 0 6px; break-after: avoid; }
h3 { font-size: 12pt; margin: 14px 0 4px; break-after: avoid; }
ul, ol { margin: 0 0 10px; }
code { font: 10pt 'Anonymous Pro', 'DejaVu Sans Mono', monospace; }
pre { font: 9.5pt/1.4 'Anonymous Pro', 'DejaVu Sans Mono', monospace; border: 1px solid #000; padding: 8px 10px;
  margin: 6px 0 14px; white-space: pre-wrap; break-inside: avoid; }
pre code { font: inherit; }
table { border-collapse: collapse; width: 100%; margin: 6px 0 16px; font-size: 9.5pt; line-height: 1.3; }
thead { display: table-header-group; }
th, td { border: 1px solid #000; padding: 3px 6px; vertical-align: top; text-align: left; }
th { font-weight: bold; }
tr { break-inside: avoid; }
td code { font-size: 8.5pt; }
td:first-child { white-space: nowrap; }
a { color: inherit; text-decoration: none; }
.refs p { padding-left: 1.27cm; text-indent: -1.27cm; text-align: left; }
`

function body(md) {
  md = md.replace(/^# .*\n+/, '')
  let html = new Marked({ gfm: true }).parse(md)
  // References: hanging indent block.
  html = html.replace(/(<h2>References<\/h2>)([\s\S]*)$/, '$1<div class="refs">$2</div>')
  return html
}

const cover = (title) => `<section class="cover">
<img src="${logo}" alt="Universidad Tecnológica de Durango">
<p class="uni">UNIVERSIDAD TECNOLÓGICA DE DURANGO</p>
<p class="area">TECNOLOGÍAS DE LA INFORMACIÓN ÁREA EN DESARROLLO DE SOFTWARE</p>
<p>${COVER.activity}</p>
<p class="title">“${esc(title)}”</p>
<p class="b">${COVER.course}</p>
<p>Team members:<br>${COVER.team.join('<br>')}</p>
<p class="b">${COVER.instructor}<br>${COVER.group}</p>
<p>${COVER.place}</p>
</section>`

function print(html, name) {
  const htmlPath = join(work, name + '.html')
  const pdfPath = join(work, name + '.pdf')
  writeFileSync(htmlPath, html)
  execFileSync(chrome, ['--headless=new', '--disable-gpu', '--no-pdf-header-footer', '--allow-file-access-from-files',
    '--virtual-time-budget=10000', `--print-to-pdf=${pdfPath}`, pathToFileURL(htmlPath).href], { stdio: 'ignore' })
  return pdfPath
}

for (const r of REPORTS) {
  const md = readFileSync(join(root, r.md), 'utf8')
  const headings = [...md.matchAll(/^## (.+)$/gm)].map((m) => m[1].trim())
  const make = (pages) => {
    const toc = `<section class="toc"><h1>TABLE OF CONTENTS</h1>${headings
      .map((h, i) => `<p><span>${esc(h)}</span><span class="lead"></span><span>${pages?.[i] ?? '0'}</span></p>`)
      .join('')}</section>`
    return `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>${esc(r.title)}</title><style>${CSS}</style></head>
<body>${cover(r.title)}${toc}${body(md)}</body></html>`
  }
  const first = print(make(null), 'report-pass1')
  // Page numbers start at 1 on the first page after the cover and the table of contents, like the example.
  const found = JSON.parse(
    execFileSync('python3', ['-c', `import json,sys
from pypdf import PdfReader
r=PdfReader(sys.argv[1]); hs=json.loads(sys.argv[2]); out=[]
texts=[(p.extract_text() or '').replace('\\n',' ') for p in r.pages]
toc=next(i for i,t in enumerate(texts) if 'TABLE OF CONTENTS' in t); start=toc+1
for h in hs:
    hit=None
    for i in range(start,len(texts)):
        if h in texts[i]:
            hit=i-toc; start=i; break
    out.append(hit)
print(json.dumps(out))`, first, JSON.stringify(headings)], { encoding: 'utf8' }),
  )
  const final = print(make(found.map((p) => p ?? '')), 'report-final')
  execFileSync('cp', [final, join(root, r.pdf)])
  console.log('✓', r.pdf, 'pages:', found.join(', '))
}
