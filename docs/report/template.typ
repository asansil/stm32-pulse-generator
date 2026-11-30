// Page layout, typography and reusable blocks of the technical report.

#let accent = rgb("#1f4e79")
#let accent-light = rgb("#e8eff7")
#let rule-color = rgb("#9aa7b4")
#let muted = rgb("#5a6570")
#let decision-color = rgb("#2e6b3a")
#let decision-light = rgb("#eaf3ec")
#let example-color = rgb("#8a5a00")
#let example-light = rgb("#fbf3e2")

#let body-font = "New Computer Modern"
#let mono-font = "DejaVu Sans Mono"

// A titled box for a design decision: what was chosen, against what, and why.
#let decision(title, body) = block(
  width: 100%,
  fill: decision-light,
  stroke: (left: 2.5pt + decision-color),
  inset: (left: 10pt, right: 10pt, top: 8pt, bottom: 8pt),
  radius: (right: 2pt),
  breakable: false,
)[
  #text(fill: decision-color, weight: "bold", size: 9.5pt)[DESIGN DECISION · #title]
  #v(5pt, weak: true)
  #set text(size: 10pt)
  #body
]

// A box for a concrete application of the library, kept apart from the
// general description so that the library itself stays application-agnostic.
#let example(title, body) = block(
  width: 100%,
  fill: example-light,
  stroke: (left: 2.5pt + example-color),
  inset: (left: 10pt, right: 10pt, top: 8pt, bottom: 8pt),
  radius: (right: 2pt),
  breakable: true,
)[
  #text(fill: example-color, weight: "bold", size: 9.5pt)[APPLICATION EXAMPLE · #title]
  #v(5pt, weak: true)
  #set text(size: 10pt)
  #body
]

// A neutral box for conventions and short definitions.
#let note(title, body) = block(
  width: 100%,
  fill: accent-light,
  stroke: (left: 2.5pt + accent),
  inset: (left: 10pt, right: 10pt, top: 8pt, bottom: 8pt),
  radius: (right: 2pt),
  breakable: true,
)[
  #text(fill: accent, weight: "bold", size: 9.5pt)[#upper(title)]
  #v(5pt, weak: true)
  #set text(size: 10pt)
  #body
]

// One card of a grid of properties: a short title and a few lines. The grid
// draws the frame, so that the cards of a row share the same height.
#let card(title, body) = [
  #text(fill: accent, weight: "bold")[#title]
  #v(4pt, weak: true)
  #set text(size: 9.5pt)
  #set par(justify: false)
  #body
]

#let cards(columns: 2, ..items) = grid(
  columns: (1fr,) * columns,
  column-gutter: 8pt,
  row-gutter: 8pt,
  inset: 9pt,
  stroke: 0.6pt + rule-color,
  fill: white,
  ..items.pos(),
)

// A caption with a shorter form for the list of figures and tables.
#let in-outline = state("in-outline", false)
#let flex-caption(long, short) = context if in-outline.get() { short } else { long }

// Reserved space for an image that has to come from an external source.
#let placeholder(height: 6cm, body) = block(
  width: 100%,
  height: height,
  stroke: (paint: example-color, thickness: 1pt, dash: "dashed"),
  fill: example-light,
  inset: 12pt,
  radius: 3pt,
)[
  #set align(center + horizon)
  #set text(fill: example-color, size: 9.5pt)
  #text(weight: "bold")[IMAGE TO BE PROVIDED] \
  #body
]

// Header row of a table, on the accent colour, repeated when the table
// continues on the next page.
#let th(..cells) = (
  table.header(..cells.pos().map(c => table.cell(fill: accent)[#text(fill: white, weight: "bold")[#c]])),
)

#let report(
  title: none,
  subtitle: none,
  author: none,
  date: none,
  version: none,
  abstract: none,
  keywords: (),
  body,
) = {
  set document(title: title, author: author, keywords: keywords)
  set text(font: body-font, size: 10.5pt, lang: "en", region: "gb")
  set par(justify: true, leading: 0.62em, spacing: 0.95em)

  set page(
    paper: "a4",
    margin: (top: 2.6cm, bottom: 2.4cm, inside: 2.5cm, outside: 2.3cm),
    header: context {
      if counter(page).get().first() > 1 {
        set text(size: 8.5pt, fill: muted)
        grid(
          columns: (1fr, 1fr),
          align(left)[#title],
          align(right)[
            // The chapter that starts on this page, else the last one before it.
            #let page-number = here().page()
            #let starting = query(heading.where(level: 1)).filter(h => h.location().page() == page-number)
            #let before = query(heading.where(level: 1).before(here()))
            #let h = if starting.len() > 0 { starting.first() } else if before.len() > 0 { before.last() } else { none }
            #if h != none {
              if h.numbering != none [#numbering(h.numbering, ..counter(heading).at(h.location())) #h.body] else [#h.body]
            }
          ],
        )
        v(-6pt)
        line(length: 100%, stroke: 0.4pt + rule-color)
      }
    },
    footer: context {
      if counter(page).get().first() > 1 {
        set text(size: 8.5pt, fill: muted)
        align(center)[#counter(page).display()]
      }
    },
  )

  // Headings: chapters start on a new page.
  set heading(numbering: "1.1")
  show heading: set text(fill: accent)
  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    v(0.6cm)
    set text(size: 20pt, weight: "bold")
    block(below: 0.9cm)[
      #if it.numbering != none [#counter(heading).display(it.numbering)#h(0.6em)]#it.body
    ]
  }
  show heading.where(level: 2): set text(size: 14pt)
  show heading.where(level: 2): set block(above: 1.4em, below: 0.8em)
  show heading.where(level: 3): set text(size: 11.5pt)
  show heading.where(level: 3): set block(above: 1.2em, below: 0.7em)

  // Code.
  show raw: set text(font: mono-font, size: 0.86em)
  show raw.where(block: true): it => block(
    width: 100%,
    fill: rgb("#f5f7f9"),
    stroke: 0.5pt + rule-color,
    inset: 8pt,
    radius: 2pt,
    it,
  )

  // Links and references in the accent colour, so they read as clickable.
  show link: set text(fill: accent)
  show ref: set text(fill: accent)
  show cite: set text(fill: accent)

  // Figures and tables: captions below figures, above tables.
  set figure(gap: 0.8em)
  show figure.where(kind: table): set figure.caption(position: top)
  show figure.caption: it => {
    set text(size: 9.5pt)
    set par(justify: true)
    // Sticky, so that a table's caption never stays behind at the bottom of a page.
    block(width: 100%, inset: (x: 0.5cm), sticky: true)[
      #text(weight: "bold", fill: accent)[#it.supplement #context it.counter.display(it.numbering):]
      #it.body
    ]
  }
  show figure: set block(breakable: false, above: 1.4em, below: 1.4em)
  // Long tables may continue on the next page rather than leave a gap.
  show figure.where(kind: table): set block(breakable: true)
  show outline: it => {
    in-outline.update(true)
    it
    in-outline.update(false)
  }

  // Tables: light grid, header on the accent colour, repeated after a break.
  set table(
    stroke: (x, y) => (
      top: if y == 0 { 0pt } else { 0.4pt + rule-color },
      bottom: 0.4pt + rule-color,
    ),
    inset: (x: 6pt, y: 5pt),
    align: left + top,
  )
  show table: set text(size: 9.5pt)
  show table: set par(justify: false)

  set math.equation(numbering: "(1)")
  set list(indent: 0.6em, body-indent: 0.5em)
  set enum(indent: 0.6em, body-indent: 0.5em)

  // Title page.
  page(header: none, footer: none, margin: (x: 2.5cm, top: 4cm, bottom: 3cm))[
    #text(size: 10pt, fill: muted, tracking: 0.15em)[TECHNICAL REPORT]
    #v(0.4cm)
    #line(length: 100%, stroke: 1.2pt + accent)
    #v(0.6cm)
    #text(size: 28pt, weight: "bold", fill: accent)[#title]
    #v(0.3cm)
    #text(size: 14pt, fill: muted)[#subtitle]
    #v(1fr)
    #grid(
      columns: (auto, 1fr),
      row-gutter: 6pt,
      column-gutter: 12pt,
      text(fill: muted)[Author], [#author],
      text(fill: muted)[Version], [#version],
      text(fill: muted)[Date], [#date],
    )
    #v(0.6cm)
    #line(length: 100%, stroke: 0.4pt + rule-color)
  ]

  // Abstract and contents.
  heading(level: 1, numbering: none, outlined: false)[Abstract]
  abstract
  if keywords.len() > 0 {
    v(0.6em)
    [*Keywords:* #keywords.join(", ").]
  }

  {
    show outline.entry.where(level: 1): set text(weight: "bold")
    show outline.entry.where(level: 1): set block(above: 1.0em)
    outline(title: [Contents], indent: auto, depth: 3)
  }

  body
}
