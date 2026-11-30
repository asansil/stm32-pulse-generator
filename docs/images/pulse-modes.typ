// The three generation modes at a glance, for the README.
// Build from the repository root:
//   typst compile --root docs/images --ignore-system-fonts docs/images/pulse-modes.typ docs/images/pulse-modes.svg

#import "@preview/cetz:0.5.3"

// White background, so that the figure reads the same in GitHub's light and
// dark themes.
#set page(width: auto, height: auto, margin: 14pt, fill: white)
#set text(font: "New Computer Modern", size: 10pt, fill: rgb("#1f2a35"))
#show raw: set text(font: "DejaVu Sans Mono", size: 8.5pt)

#let ink = rgb("#1f2a35")
#let blue = rgb("#1f4e79")
#let green = rgb("#2e6b3a")
#let red = rgb("#b02a2a")
#let amber = rgb("#a86a00")
#let grey = rgb("#7a8590")

#cetz.canvas(length: 1cm, {
  import cetz.draw: *

  let x-end = 13.0
  let amp = 0.6

  // One pulse train from its rising edges and high times.
  let train(y, rises, highs) = {
    let pts = ((0, y),)
    for (r, h) in rises.zip(highs) {
      pts += ((r, y), (r, y + amp), (r + h, y + amp), (r + h, y))
    }
    pts.push((x-end, y))
    line(..pts, stroke: 1.3pt + blue)
  }
  let title(y, name, call) = {
    content((0, y + 1.75), text(weight: "bold", size: 11pt, fill: blue)[#name], anchor: "west")
    content((x-end, y + 1.75), call, anchor: "east")
  }
  let marker(x, y, body, col) = {
    line((x, y - 0.15), (x, y + 0.95), stroke: (paint: col, thickness: 0.8pt, dash: "dashed"))
    content((x, y - 0.4), text(size: 8.5pt, fill: col)[#body])
  }
  let span(a, b, y, body, col) = {
    line((a, y), (b, y), stroke: 0.6pt + col, mark: (start: "stealth", end: "stealth", fill: col, scale: 0.5))
    content(((a + b) / 2, y + 0.22), text(size: 8pt, fill: col)[#body])
  }

  // Fixed count: N pulses at one frequency, then the library stops itself.
  let y = 7.2
  title(y, [Fixed count], [`start_fixed_count(pg, hz, 6)`])
  let fc = range(6).map(i => 0.4 + i * 1.4)
  train(y, fc, fc.map(_ => 0.7))
  span(fc.at(0), fc.at(1), y + 0.95, [1 / hz], grey)
  marker(fc.last() + 1.4, y, [`COMPLETE`: stops by itself after N pulses], green)

  // Continuous: one frequency, changed on the fly, until stop().
  y = 3.6
  title(y, [Continuous], [`start_continuous(pg, hz)` · `set_frequency(pg, hz)` · `stop(pg)`])
  let slow = range(4).map(i => 0.4 + i * 1.4)
  let fast = range(9).map(i => 6.0 + i * 0.7)
  train(y, slow + fast, slow.map(_ => 0.7) + fast.map(_ => 0.35))
  marker(5.9, y, [`set_frequency()`: the new rate starts with the next period], red)
  marker(12.4, y, [`stop()`], grey)

  // Scheduled: every interval chosen by the caller, here a ramp up and down.
  y = 0
  title(y, [Scheduled], [`queue_events(pg, intervals, n)` · `start_scheduled(pg)`])
  let iv = (1.6, 1.2, 0.9, 0.75, 0.65, 0.65, 0.65, 0.75, 0.9, 1.2, 1.6)
  let rises = ()
  let t = 0.4
  for d in iv { rises.push(t); t += d }
  rises.push(t)
  let highs = iv.map(d => d / 2) + (0.8,)
  train(y, rises, highs)
  span(rises.at(0), rises.at(1), y + 0.95, [interval 1], grey)
  span(rises.at(5), rises.at(6), y + 0.95, [interval 6], grey)
  content((6.5, y - 0.4), text(size: 8.5pt, fill: amber)[each interval is queued by the caller while the train plays])
})
