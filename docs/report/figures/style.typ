// Shared drawing style and helpers for the report's diagrams.

#import "@preview/cetz:0.5.3"

#let ink = rgb("#1f2a35")
#let blue = rgb("#1f4e79")
#let blue-fill = rgb("#dce7f3")
#let green = rgb("#2e6b3a")
#let green-fill = rgb("#e1efe4")
#let amber = rgb("#a86a00")
#let amber-fill = rgb("#fbeccd")
#let red = rgb("#b02a2a")
#let grey = rgb("#7a8590")
#let grey-fill = rgb("#eef1f4")

#let wave-stroke = 1.1pt + blue
#let thin = 0.5pt + grey
#let guide = (paint: grey, thickness: 0.5pt, dash: "dashed")

#let fig-text(body) = text(size: 8pt, fill: ink, body)
#let small(body) = text(size: 7pt, fill: ink, body)
#let label-text(body) = text(size: 8pt, fill: ink, weight: "bold", body)

// A digital waveform from a list of levels (0 or 1), one per slot of width w,
// drawn between y0 (low) and y0 + amp (high).
#let wave(levels, x0: 0, y0: 0, amp: 0.5, w: 1, st: wave-stroke) = {
  import cetz.draw: *
  let pts = ()
  let prev = none
  for (i, l) in levels.enumerate() {
    let x = x0 + i * w
    let y = y0 + l * amp
    if prev != none and prev != l {
      pts.push((x, y0 + prev * amp))
    }
    pts.push((x, y))
    pts.push((x + w, y))
    prev = l
  }
  line(..pts, stroke: st)
}

// A clock: one pulse per slot, high for the first half.
#let clock(n, x0: 0, y0: 0, amp: 0.4, w: 1, st: 0.8pt + ink) = {
  import cetz.draw: *
  let pts = ((x0, y0),)
  for i in range(n) {
    let x = x0 + i * w
    pts.push((x, y0))
    pts.push((x, y0 + amp))
    pts.push((x + w / 2, y0 + amp))
    pts.push((x + w / 2, y0))
  }
  pts.push((x0 + n * w, y0))
  line(..pts, stroke: st)
}

// A staircase of counter values, one per slot, scaled by h per unit.
#let staircase(values, x0: 0, y0: 0, h: 0.2, w: 1, st: 1pt + ink) = {
  import cetz.draw: *
  let pts = ()
  for (i, v) in values.enumerate() {
    let x = x0 + i * w
    pts.push((x, y0 + v * h))
    pts.push((x + w, y0 + v * h))
  }
  line(..pts, stroke: st)
}

// A labelled box with centred text.
#let box-node(a, b, body, bg: white, st: 0.8pt + blue, name: none, radius: 2pt) = {
  import cetz.draw: *
  rect(a, b, fill: bg, stroke: st, radius: radius, name: name)
  content(((a.at(0) + b.at(0)) / 2, (a.at(1) + b.at(1)) / 2), align(center, fig-text(body)))
}

// A label on a white background, so that it stays legible over lines.
#let tag(body, size: 7pt, col: ink) = box(fill: white, inset: (x: 1.5pt, y: 1pt), text(size: size, fill: col, body))

// An arrow in colour col, solid or dashed, with marks at the end (or both).
#let arrow(..pts, col: ink, thickness: 0.8pt, dashed: false, both: false) = {
  import cetz.draw: *
  let s = (paint: col, thickness: thickness, dash: if dashed { "dashed" } else { none })
  let m = (fill: col, scale: 0.6)
  let marks = if both { (start: "stealth", end: "stealth", ..m) } else { (end: "stealth", ..m) }
  line(..pts.pos(), stroke: s, mark: marks)
}
