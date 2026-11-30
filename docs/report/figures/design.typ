// Library-level figures: architecture, modes, pulse shape, states, a call
// sequence and the output pin from reset.

#import "style.typ": *

// Layers of a firmware using the library.
#let architecture = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let w = 11.0
  // Application.
  box-node((0, 7.6), (w, 8.8), [*Application* \ owns each instance and its DMA buffer, starts movements, handles events],
    bg: amber-fill, st: 0.8pt + amber)
  // Library.
  rect((0, 4.4), (w, 6.6), fill: green-fill, stroke: 0.8pt + green, radius: 2pt)
  content((0.2, 6.3), fig-text[*pulse_generator library*: `include/`, `src/` (C99, no vendor headers)], anchor: "west")
  box-node((0.3, 4.6), (5.3, 5.9), [*Core* \ `pulse_generator.h/.c` \ engine, three modes, validation, events])
  box-node((5.7, 4.6), (10.7, 5.9), [*Optional utilities* \ `pulse_generator_util.h/.c` \ unit conversions, spread, timeline])
  // Boundary.
  line((0, 4.0), (w, 4.0), stroke: guide)
  content((w - 0.1, 4.08), text(size: 6.5pt, fill: grey)[#sym.arrow.t platform-independent], anchor: "south-east")
  content((w - 0.1, 3.92), text(size: 6.5pt, fill: grey)[#sym.arrow.b platform-specific], anchor: "north-east")
  // Port.
  rect((0, 1.9), (w, 3.6), fill: blue-fill, stroke: 0.8pt + blue, radius: 2pt)
  content((0.2, 3.3), fig-text[*Platform port*], anchor: "west")
  box-node((0.3, 2.05), (5.3, 3.0), [`pulse_generator_ops_t`: six hooks, \ one const table for every output])
  box-node((5.7, 2.05), (10.7, 3.0), [`hw` handle: one per output \ (timer, channel, DMA stream)])
  // HAL and hardware.
  box-node((0, 0.9), (w, 1.5), [Vendor HAL and generated initialisation (clocks, GPIO, timer, DMA, interrupts)],
    bg: grey-fill, st: 0.8pt + grey)
  box-node((0, -0.2), (w, 0.4), [Timer in PWM mode 1 with `ARR`/`CCR` preload #sym.arrow.l DMA burst #sym.arrow.l circular DMA stream],
    bg: grey-fill, st: 0.8pt + grey)

  // Calls going down.
  arrow((1.2, 7.6), (1.2, 6.6), col: blue, thickness: 1pt)
  content((1.4, 7.1), small[`init`, `start_*`, `stop`, `set_frequency`, `queue_events`, ...], anchor: "west")
  arrow((1.2, 4.4), (1.2, 3.6), col: blue, thickness: 1pt)
  content((1.4, 4.2), small[hooks(`hw`, ...)], anchor: "west")
  arrow((1.2, 1.9), (1.2, 1.5), col: blue, thickness: 1pt)
  arrow((1.2, 0.9), (1.2, 0.4), col: blue, thickness: 1pt)
  // Notifications going up.
  arrow((8.0, 6.6), (8.0, 7.6), col: green, dashed: true)
  content((8.2, 7.1), small[`on_event()`], anchor: "west")
  arrow((9.6, 7.6), (9.6, 6.6), col: red, dashed: true)
  arrow((w, 0.1), (w + 0.6, 0.1), (w + 0.6, 8.2), (w, 8.2), col: red, dashed: true)
  content((w + 0.85, 4.1), text(size: 6.5pt, fill: red)[HT / TC interrupt #sym.arrow HAL callback #sym.arrow `notify_dma_*()`], angle: 90deg)

  // Host tests.
  rect((w + 1.3, 1.9), (w + 4.3, 3.6), stroke: (paint: grey, thickness: 0.8pt, dash: "dashed"), radius: 2pt)
  content((w + 2.8, 2.75), align(center, small[*Host tests* \ mock platform: \ simulated stream \ and pin timeline]))
})

// The three modes at a glance: what each one puts on the pin.
#let modes-overview = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let row(y, label, rises, highs, x-end, note) = {
    content((-0.2, y + 0.25), fig-text[*#label*], anchor: "east")
    let pts = ((0, y),)
    for (r, hgt) in rises.zip(highs) {
      pts += ((r, y), (r, y + 0.5), (r + hgt, y + 0.5), (r + hgt, y))
    }
    pts.push((x-end, y))
    line(..pts, stroke: wave-stroke)
    content((x-end + 0.15, y + 0.25), small[#note], anchor: "west")
  }
  // Fixed count: 6 pulses at 0.8, then stop.
  let fc = range(6).map(i => 0.3 + i * 0.8)
  row(3.0, [Fixed count], fc, fc.map(_ => 0.4), 6.4, [$N$ pulses, then COMPLETE])
  line((5.1, 2.9), (5.1, 3.7), stroke: (paint: green, thickness: 0.6pt, dash: "dotted"))
  // Continuous: 0.8 period, then 0.4 after a change.
  let c1 = range(4).map(i => 0.3 + i * 0.8)
  let c2 = range(8).map(i => 3.5 + i * 0.4)
  row(1.6, [Continuous], c1 + c2, c1.map(_ => 0.4) + c2.map(_ => 0.2), 6.4, [until `stop()`])
  line((3.5, 1.5), (3.5, 2.3), stroke: (paint: red, thickness: 0.6pt, dash: "dotted"))
  content((3.5, 2.45), text(size: 6.5pt, fill: red)[`set_frequency()`])
  // Scheduled: irregular intervals.
  let s = (0.3, 1.5, 2.3, 2.8, 3.15, 3.45, 3.75, 4.1, 4.6, 5.4)
  let iv = s.slice(1).zip(s.slice(0, -1)).map(((a, b)) => a - b)
  row(0.2, [Scheduled], s, iv.map(v => v / 2) + (0.4,), 6.4, [any intervals, fed while playing])
})

// Pulse shapes on the same three periods.
#let pulse-shapes = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let periods = (3.0, 3.0, 1.6, 1.6, 1.0)
  let starts = ()
  let t = 0
  for p in periods { starts.push(t); t += p }
  let draw(y, highs, label) = {
    content((-0.2, y + 0.25), fig-text[*#label*], anchor: "east")
    let pts = ((0, y),)
    for (s, hg) in starts.zip(highs) {
      pts += ((s, y), (s, y + 0.55), (s + hg, y + 0.55), (s + hg, y))
    }
    pts.push((t, y))
    line(..pts, stroke: wave-stroke)
  }
  draw(1.6, periods.map(p => p / 2), [HALF_PERIOD])
  draw(0.2, periods.map(_ => 0.5), [FIXED_WIDTH])
  // Dimensions.
  arrow((0, 2.4), (3.0, 2.4), col: grey, both: true, thickness: 0.5pt)
  content((1.5, 2.6), small[period])
  arrow((0, 0.95), (0.5, 0.95), col: amber, both: true, thickness: 0.5pt)
  content((0.25, 1.15), text(size: 7pt, fill: amber)[`width_ns`])
  for s in starts {
    line((s, 0), (s, 2.3), stroke: (paint: grey, thickness: 0.4pt, dash: "dotted"))
  }
  content((t + 0.15, 1.85), small[high = period / 2], anchor: "west")
  content((t + 0.15, 0.45), small[high = width, \ whatever the period], anchor: "west")
})

// The three states and what moves an instance between them.
#let states = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let node(pos, name, body, fill, col) = {
    circle(pos, radius: (1.15, 0.6), fill: fill, stroke: 1pt + col, name: name)
    content(pos, fig-text[*#body*])
  }
  node((0, 2.6), "idle", [IDLE], grey-fill, grey)
  node((8, 2.6), "running", [RUNNING], green-fill, green)
  node((4, 0), "armed", [ARMED], blue-fill, blue)

  arrow((1.15, 2.85), (6.85, 2.85), col: ink)
  content((4, 3.15), small[`start_fixed_count()`, `start_continuous()`])
  arrow((6.85, 2.35), (1.15, 2.35), col: ink)
  content((4, 2.05), small[COMPLETE, UNDERRUN, `stop()`])

  arrow((0.3, 2.0), (2.95, 0.2), col: blue)
  content((0.75, 0.85), small[`prepare_scheduled()`], anchor: "east")
  arrow((3.4, 0.55), (0.9, 2.1), col: blue, dashed: true)
  content((2.6, 1.6), small[`init()`], anchor: "west")

  arrow((5.05, 0.25), (7.4, 2.0), col: blue)
  content((7.0, 0.85), small[`start_scheduled()`], anchor: "west")
  arrow((7.0, 2.05), (4.75, 0.5), col: blue)
  content((5.15, 1.75), small[COMPLETE, UNDERRUN, \ `stop()`], anchor: "east")
})

// A fixed-count movement through the layers, as on the STM32F4 port.
#let sequence = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let xs = (0, 4.0, 8.0, 12.0)
  let names = ([Application], [Library], [Platform port], [Timer + DMA])
  let top = 9.6
  let bottom = 0
  for (x, n) in xs.zip(names) {
    rect((x - 1.25, top), (x + 1.25, top + 0.6), fill: blue-fill, stroke: 0.7pt + blue, radius: 2pt)
    content((x, top + 0.3), fig-text[*#n*])
    line((x, top), (x, bottom), stroke: (paint: grey, thickness: 0.5pt, dash: "dashed"))
  }
  let msg(y, a, b, body, col: ink, dashed: false) = {
    arrow((xs.at(a), y), (xs.at(b), y), col: col, dashed: dashed)
    let mid = (xs.at(a) + xs.at(b)) / 2
    content((mid, y + 0.2), tag(body, col: if col == grey { ink } else { col }))
  }
  let self(y, a, body) = {
    arrow((xs.at(a), y), (xs.at(a) + 0.5, y), (xs.at(a) + 0.5, y - 0.35), (xs.at(a), y - 0.35), col: ink)
    content((xs.at(a) + 0.6, y - 0.17), small[#body], anchor: "west")
  }
  msg(9.0, 0, 1, [`start_fixed_count(hz, n)`])
  msg(8.4, 1, 2, [`get_entry_layout()`, `get_tick_hz()`, `get_period_max()`])
  self(7.9, 1, [validate, fill both halves])
  msg(7.1, 1, 2, [`stream_start(buffer, words)`])
  msg(6.6, 2, 3, [prime, `UG`, PWM 1, `CEN`])
  msg(6.0, 1, 0, [`OK` (returns at once)], dashed: true, col: grey)

  // Refill loop.
  rect((-1.4, 2.3), (13.4, 5.5), stroke: (paint: amber, thickness: 0.6pt, dash: "dashed"), radius: 2pt)
  content((-1.3, 5.3), text(size: 6.5pt, fill: amber)[*loop* every half buffer], anchor: "west")
  msg(4.9, 3, 0, [HT / TC interrupt #sym.arrow HAL callback], col: red, dashed: true)
  msg(4.3, 0, 1, [`notify_dma_half_complete()` / `notify_dma_complete()`])
  msg(3.7, 1, 2, [`get_stream_remaining()`])
  self(3.2, 1, [not late: refill that half])

  // End.
  msg(1.7, 1, 2, [`stream_stop()`])
  msg(1.2, 2, 3, [forced low, DMA and counter stopped])
  msg(0.6, 1, 0, [`on_event(COMPLETE)`], col: green, dashed: true)
})

// Who drives the output pin from reset on, and what the line does.
#let pin-from-reset = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let seg = ((0, 3.2, [nothing: \ floating input], white, grey),
             (3.2, 7.4, [only the pull-down: alternate \ function, `CCxE` = 0], amber-fill, amber),
             (7.4, 12.6, [the timer: PWM, or forced inactive \ between movements], green-fill, green))
  content((-0.2, 2.45), fig-text[*Driven by*], anchor: "east")
  for (a, b, body, fill, col) in seg {
    rect((a, 2.0), (b, 2.9), fill: fill, stroke: 0.6pt + col)
    content(((a + b) / 2, 2.45), align(center, small[#body]))
  }
  // Lines.
  content((-0.2, 1.2), fig-text[Internal pull-down only], anchor: "east")
  rect((0, 0.95), (3.2, 1.45), fill: rgb("#f3dede"), stroke: none)
  content((1.6, 1.2), text(size: 6.5pt, fill: red)[undefined: may read high])
  line((3.2, 0.95), (8.2, 0.95), (8.2, 1.45), (8.6, 1.45), (8.6, 0.95), (9.4, 0.95), (9.4, 1.45), (9.8, 1.45), (9.8, 0.95), (12.6, 0.95), stroke: wave-stroke)
  content((-0.2, 0.25), fig-text[External pull-down], anchor: "east")
  line((0, 0), (8.2, 0), (8.2, 0.5), (8.6, 0.5), (8.6, 0), (9.4, 0), (9.4, 0.5), (9.8, 0.5), (9.8, 0), (12.6, 0), stroke: wave-stroke)
  // Markers.
  for (x, lbl) in ((0, [reset]), (3.2, [timer GPIO init]), (7.4, [first `stream_start()`])) {
    line((x, -0.2), (x, 3.0), stroke: (paint: grey, thickness: 0.5pt, dash: "dotted"))
    content((x, -0.4), small[#lbl])
  }
})
