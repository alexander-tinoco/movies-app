# docs-pdf

Builds the APA 7 PDFs in [`docs/pdf`](../../docs/pdf) from the Markdown in [`docs/`](../../docs): a title page, page numbers at the top right, Times New Roman 12 pt with double spacing, 2.54 cm margins, APA heading levels, numbered tables and figures (Mermaid diagrams and screenshots), and a reference list. The complete report also gets an abstract and a table of contents with page numbers.

```bash
cd tools/docs-pdf
npm install
npm run build
```

You need Google Chrome or Chromium, and Python 3 with `pypdf` (used to read back the page numbers for the table of contents). Edit the Markdown, not the PDFs; the title page, introductions and references are set in `build.mjs`.
