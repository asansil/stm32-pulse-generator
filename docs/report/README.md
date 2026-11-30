# Technical report

Source of the technical report, written in [Typst](https://typst.app). Everything it needs
to compile is inside this folder; the PDF is not versioned. CI builds it on every push and
pull request and attaches it to each GitHub release.

## Build

Install Typst 0.15.1 (for example `winget install --id Typst.Typst`), then, from the
repository root:

```sh
typst compile --root docs/report --ignore-system-fonts docs/report/main.typ build/report/STM32_Pulse_Generator.pdf
```

`--root` keeps the build inside this folder and `--ignore-system-fonts` uses only the fonts
bundled with Typst, so the result is the same on any machine. The first build downloads the
pinned `@preview/cetz` package.

For a live preview while editing, replace `compile` with `watch`.

## Layout

| Path | Content |
|---|---|
| `main.typ` | Entry point: title page, abstract, chapter list |
| `template.typ` | Page layout, typography, boxes (design decision, application example, notes), placeholders |
| `chapters/` | One file per chapter |
| `figures/*.typ` | Diagrams drawn with CeTZ; `style.typ` holds the shared colours and helpers |
| `figures/*.png` | Logic-analyser captures |
| `refs.bib` | Bibliography (BibTeX), cited with `@key` |

Images that must come from an external source are marked in the PDF with an
"image to be provided" box that names the expected file under `figures/`.
