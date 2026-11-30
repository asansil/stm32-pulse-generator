// DMA engine figures. Values that come from the library's algorithms are
// computed here with the same rules as src/pulse_generator.c.

#import "style.typ": *

// next_segment(): split a period into as few entries of at most s ticks as
// possible, longer ones first, with the high time laid from the start.
// Returns an array of (length, compare).
#let split(period, high, s) = {
  let count = calc.div-euclid(period, s) + if calc.rem(period, s) != 0 { 1 } else { 0 }
  let out = ()
  let start = 0
  for i in range(count) {
    let piece = calc.div-euclid(period, count) + if i < calc.rem(period, count) { 1 } else { 0 }
    let left = if high > start { high - start } else { 0 }
    let cmp = if left > piece { piece + 1 } else { left }
    out.push((piece, cmp))
    start += piece
  }
  out
}

// From the buffer in RAM to the pin.
#let data-path = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  // Buffer.
  content((1.3, 4.35), fig-text[*DMA buffer* (RAM, $N$ entries)])
  for i in range(6) {
    let y = 3.6 - i * 0.55
    let fill = if i < 3 { blue-fill } else { amber-fill }
    let col = if i < 3 { blue } else { amber }
    rect((0, y), (2.6, y + 0.5), fill: fill, stroke: 0.5pt + col)
    content((1.3, y + 0.25), small[entry #i: `ARR`, `RCR`, `CCR`])
  }

  // DMA.
  box-node((3.6, 2.2), (6.0, 3.4), [*DMA stream* \ circular, burst \ on update request], bg: grey-fill, st: 0.8pt + grey)
  arrow((2.6, 2.8), (3.6, 2.8), col: blue, thickness: 1.1pt)

  // Timer.
  rect((7.0, 0.6), (13.4, 4.2), fill: green-fill, stroke: 0.8pt + green, radius: 2pt)
  content((10.2, 3.95), fig-text[*Timer*])
  box-node((7.3, 2.3), (9.5, 3.4), [preload \ `ARR`, `CCR`], bg: white, st: 0.7pt + green)
  box-node((10.3, 2.3), (12.5, 3.4), [active \ `ARR`, `CCR`], bg: white, st: 0.7pt + green)
  arrow((6.0, 2.8), (7.3, 2.8), col: blue, thickness: 1.1pt)
  arrow((9.5, 2.85), (10.3, 2.85), col: green)
  content((9.9, 3.25), text(size: 6.5pt, fill: green)[UEV])
  box-node((10.3, 0.85), (12.5, 1.75), [`CNT` vs `CCR` \ PWM mode 1], bg: white, st: 0.7pt + green)
  arrow((11.4, 2.3), (11.4, 1.75), col: green)
  arrow((12.5, 1.3), (14.2, 1.3), col: blue, thickness: 1.2pt)
  content((14.3, 1.3), fig-text[pin], anchor: "west")
  // Update request.
  arrow((8.4, 2.3), (8.4, 1.3), (4.8, 1.3), (4.8, 2.2), col: green, dashed: true)
  content((6.6, 1.05), tag[update event: DMA request])

  // CPU refill.
  box-node((3.6, -0.6), (6.0, 0.4), [CPU: refill a half \ on HT / TC], bg: white, st: 0.7pt + red)
  arrow((3.6, -0.1), (1.3, -0.1), (1.3, 0.85), col: red, dashed: true)
})

// A 1 kHz period at 84 MHz split into entries of at most 5250 ticks, for two
// pulse shapes.
#let split-example = {
  let period = 84000
  let s = 5250
  cetz.canvas(length: 1cm, {
    import cetz.draw: *
    let scale = 13.0 / period
    let rowfig(y, high, label) = {
      let entries = split(period, high, s)
      content((0, y + 1.65), fig-text[*#label*], anchor: "west")
      // Pin.
      line((0, y + 0.8), (0, y + 1.35), (high * scale, y + 1.35), (high * scale, y + 0.8), (13, y + 0.8), stroke: wave-stroke)
      // Entries.
      let x = 0
      for (len, cmp) in entries {
        let w = len * scale
        let (fill, col) = if cmp == len + 1 { (green-fill, green) } else if cmp == 0 { (white, grey) } else { (amber-fill, amber) }
        rect((x, y), (x + w, y + 0.6), fill: fill, stroke: 0.5pt + grey)
        content((x + w / 2, y + 0.3), text(size: 5.5pt)[#cmp])
        x += w
      }
    }
    rowfig(2.4, 42000, [HALF_PERIOD: high = 42 000 ticks])
    rowfig(0, 8400, [FIXED_WIDTH 100 µs: high = 8400 ticks])
    // Axis.
    line((0, -0.3), (13, -0.3), stroke: thin)
    for t in range(0, 1001, step: 250) {
      let x = t * 84 * scale
      line((x, -0.3), (x, -0.4), stroke: thin)
      content((x, -0.6), small[#t µs])
    }
    // Legend.
    let lg(x, fill, col, body) = {
      rect((x, -1.25), (x + 0.4, -1.0), fill: fill, stroke: 0.5pt + grey)
      content((x + 0.5, -1.12), small[#body], anchor: "west")
    }
    lg(0.5, green-fill, green, [`length + 1`: high throughout])
    lg(4.8, amber-fill, amber, [`1 … length`: falls in this entry])
    lg(9.2, white, grey, [`0`: low throughout])
  })
}

// One entry playing, one waiting in preload, fetched one update ahead.
#let preload-pipeline = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let w = 2.2
  let playing = ([priming], [entry 0], [entry 1], [entry 2], [entry 3])
  let preload = ([entry 0], [entry 1], [entry 2], [entry 3], [entry 4])
  content((-0.2, 1.75), fig-text[*Active (on the pin)*], anchor: "east")
  content((-0.2, 0.55), fig-text[*Preload registers*], anchor: "east")
  for i in range(5) {
    let x = i * w
    rect((x, 1.5), (x + w, 2.0), fill: if i == 0 { grey-fill } else { green-fill }, stroke: 0.5pt + green)
    content((x + w / 2, 1.75), small[#playing.at(i)])
    rect((x, 0.3), (x + w, 0.8), fill: blue-fill, stroke: 0.5pt + blue)
    content((x + w / 2, 0.55), small[#preload.at(i)])
    // UEV and DMA fetch at the start of each slot.
    line((x, -0.1), (x, 2.4), stroke: (paint: green, thickness: 0.5pt, dash: "dotted"))
    content((x, 2.6), text(size: 6.5pt, fill: green)[#if i == 0 [`UG`] else [UEV]])
    arrow((x + 0.15, 0.8), (x + w - 0.15, 1.5), col: grey, thickness: 0.5pt)
  }
  for i in range(5) {
    content((i * w + w / 2, -0.3), text(size: 6.5pt, fill: blue)[DMA writes #preload.at(i)])
  }
  arrow((0, -0.75), (5 * w, -0.75), col: grey)
  content((5 * w / 2, -1.0), small[time])
})

// Circular buffer and refills, N = 8: each half is rewritten while the stream
// reads the other one.
#let refill = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let ew = 0.55
  let halves = ([first half], [second half])
  // Stream position over three half-laps.
  content((-0.2, 2.05), fig-text[*Stream reads*], anchor: "east")
  for lap in range(2) {
    for half in range(2) {
      for e in range(4) {
        let x = (lap * 8 + half * 4 + e) * ew
        let (fill, col) = if half == 0 { (blue-fill, blue) } else { (amber-fill, amber) }
        rect((x, 1.8), (x + ew, 2.3), fill: fill, stroke: 0.4pt + col)
        content((x + ew / 2, 2.05), text(size: 5.5pt)[#(half * 4 + e)])
      }
      let x = (lap * 8 + half * 4 + 4) * ew
      line((x, 1.7), (x, 2.6), stroke: 0.6pt + red)
      content((x, 2.75), text(size: 6pt, fill: red)[#if half == 0 [HT] else [TC]])
    }
  }
  // Refills.
  content((-0.2, 1.0), fig-text[*CPU refills*], anchor: "east")
  let refill-box(start, len, body, col, fill) = {
    rect((start * ew, 0.75), ((start + len) * ew, 1.25), fill: fill, stroke: 0.6pt + col, radius: 2pt)
    content(((start + len / 2) * ew, 1.0), text(size: 6pt)[#body])
  }
  refill-box(4.1, 1.6, [first half], blue, blue-fill)
  refill-box(8.1, 1.6, [second half], amber, amber-fill)
  refill-box(12.1, 1.6, [first half], blue, blue-fill)
  // Deadline.
  arrow((4.0 * ew, 0.35), (8.0 * ew, 0.35), col: grey, both: true, thickness: 0.5pt)
  content((6.0 * ew, 0.12), small[deadline: before the stream returns to it])
  // Late case.
  content((-0.2, -1.15), fig-text[*Late refill*], anchor: "east")
  for e in range(9) {
    let x = e * ew
    let half = if e < 4 or e == 8 { 0 } else { 1 }
    let (fill, col) = if half == 0 { (blue-fill, blue) } else { (amber-fill, amber) }
    rect((x, -1.4), (x + ew, -0.9), fill: fill, stroke: 0.4pt + col)
  }
  line((4 * ew, -1.5), (4 * ew, -0.8), stroke: 0.6pt + red)
  content((4 * ew, -0.65), text(size: 6pt, fill: red)[HT])
  arrow((8.5 * ew, -1.9), (8.5 * ew, -1.4), col: red)
  content((8.7 * ew, -1.8), text(size: 6.5pt, fill: red)[serviced only here: the stream is already back in the first half #sym.arrow stop, pin low, UNDERRUN], anchor: "west")
})

// Bounds computed from the configuration against the latencies measured.
#let latency = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let sx = 2.6  // cm per ms
  let rows = (
    // (label, buffer ms, buffer text, extra ms, extra text, extra colour, measured)
    ([Scheduled, 5 kHz], 1.7, [buffer: 34 × 50 µs], 2.2, [11 events queued ahead], green-fill, (3.234, 3.820)),
    ([Continuous 1 #sym.arrow 5 kHz], 2.125, [buffer: 34 × 62.5 µs], 1.0, [rest of a 1 ms period], amber-fill, (1.209,)),
    ([Continuous 5 #sym.arrow 25 kHz], 1.7, [buffer: 34 × 50 µs], 0.2, [], amber-fill, (1.009,)),
    ([Continuous 25 kHz #sym.arrow 20 Hz], 1.36, [buffer: 34 × 40 µs], 0, [], white, (0.976,)),
  )
  for (i, (lbl, b, bt, e, et, ef, m)) in rows.enumerate() {
    let y = (3 - i) * 0.9
    content((-0.2, y + 0.3), fig-text[#lbl], anchor: "east")
    rect((0, y), (b * sx, y + 0.6), fill: blue-fill, stroke: 0.5pt + blue)
    content((0.1, y + 0.3), small[#bt], anchor: "west")
    if e > 0 {
      rect((b * sx, y), ((b + e) * sx, y + 0.6), fill: ef, stroke: 0.5pt + grey)
      if et != [] { content((b * sx + 0.1, y + 0.3), small[#et], anchor: "west") }
    }
    if m.len() == 2 {
      line((m.at(0) * sx, y + 0.3), (m.at(1) * sx, y + 0.3), stroke: 2.5pt + red)
      content((m.at(1) * sx + 0.15, y + 0.3), text(size: 6.5pt, fill: red)[measured 3.2–3.8 ms], anchor: "west")
    } else {
      let x = m.at(0) * sx
      line((x - 0.1, y + 0.3), (x, y + 0.45), (x + 0.1, y + 0.3), (x, y + 0.15), close: true, fill: red, stroke: none)
      content((x, y + 0.75), text(size: 6.5pt, fill: red)[measured #m.at(0) ms])
    }
  }
  // Note for the 5 -> 25 kHz extra.
  content((1.9 * sx + 0.1, 0.9 + 0.3), small[rest of a 200 µs period], anchor: "west")
  // Axis.
  line((0, -0.2), (4.2 * sx, -0.2), stroke: thin)
  for t in range(0, 5) {
    line((t * sx, -0.2), (t * sx, -0.3), stroke: thin)
    content((t * sx, -0.5), small[#t])
  }
  content((2.1 * sx, -0.9), small[time from the change, or from queueing the event, to the pin (ms)])
})

// A frequency change from 20 Hz to 1 kHz requested 24 ms into a period.
#let set-frequency = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let sx = 0.16  // cm per ms
  let y = 0
  let pts = ((0, y), (0, y + 0.6), (25 * sx, y + 0.6), (25 * sx, y), (50 * sx, y))
  for k in range(30) {
    let t = 50 + k
    pts += ((t * sx, y), (t * sx, y + 0.6), ((t + 0.5) * sx, y + 0.6), ((t + 0.5) * sx, y))
  }
  pts.push((82 * sx, y))
  line(..pts, stroke: wave-stroke)
  // Request marker.
  line((24 * sx, -0.3), (24 * sx, 1.4), stroke: (paint: red, thickness: 0.7pt, dash: "dashed"))
  content((24 * sx, 1.6), text(size: 6.5pt, fill: red)[`set_frequency(1000)`])
  arrow((24 * sx, 1.0), (50 * sx, 1.0), col: red, both: true, thickness: 0.6pt)
  content((37 * sx, 1.22), text(size: 6.5pt, fill: red)[25.975 ms measured])
  content((12.5 * sx, -0.35), small[20 Hz: the 50 ms period already begun plays whole])
  content((66 * sx, -0.35), small[1 kHz from the next period on])
  line((50 * sx, -0.2), (50 * sx, 0.9), stroke: (paint: grey, thickness: 0.5pt, dash: "dotted"))
})

// Scheduled worked example: queue [1000, 1000, 400] then finish, tick 2 MHz.
#let scheduled-example = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let sx = 0.0046  // cm per tick
  let rises = (1000, 2000, 2400)
  let falls = (1500, 2200, 2600)
  let end = 2800
  let pts = ((0, 0),)
  for (r, f) in rises.zip(falls) {
    pts += ((r * sx, 0), (r * sx, 0.7), (f * sx, 0.7), (f * sx, 0))
  }
  pts.push((end * sx, 0))
  line(..pts, stroke: wave-stroke)
  content((-0.2, 0.35), fig-text[*pin*], anchor: "east")
  // Edge ticks.
  for t in (0, 1000, 1500, 2000, 2200, 2400, 2600, 2800) {
    line((t * sx, -0.1), (t * sx, -0.25), stroke: thin)
    content((t * sx, -0.45), text(size: 6pt)[#t])
  }
  content((end * sx + 0.45, -0.45), small[ticks], anchor: "west")
  // Periods.
  let per(a, b, y, body, col) = {
    arrow((a * sx, y), (b * sx, y), col: col, both: true, thickness: 0.5pt)
    content(((a + b) / 2 * sx, y + 0.25), text(size: 6.5pt, fill: col)[#body])
  }
  per(0, 1000, 1.1, [lead-in: event 1 (1000), no pulse], grey)
  per(1000, 2000, 1.1, [event 2 (1000): high 500], blue)
  per(2000, 2400, 1.75, [event 3 (400): high 200], blue)
  per(2400, 2800, 1.1, [own 400 again], amber)
})
