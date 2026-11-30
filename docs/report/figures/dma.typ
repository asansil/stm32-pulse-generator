// DMA background figures: the transfer path, the three stream modes, and a
// timer DMA burst.

#import "style.typ": *

// CPU, DMA controller, memory and a peripheral, and who talks to whom.
#let dma-concept = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  box-node((0, 0), (3.2, 1.4), [*Memory* \ (SRAM buffer)], bg: grey-fill, st: 0.8pt + grey)
  box-node((5.4, 0), (8.6, 1.4), [*DMA controller* \ (stream)], bg: blue-fill)
  box-node((10.8, 0), (14, 1.4), [*Peripheral* \ (e.g. a timer)], bg: green-fill, st: 0.8pt + green)
  box-node((5.4, 3.0), (8.6, 4.2), [*CPU*], bg: white, st: 0.8pt + ink)

  arrow((3.2, 0.95), (5.4, 0.95), col: blue, thickness: 1.2pt)
  content((4.3, 1.2), small[read])
  arrow((8.6, 0.95), (10.8, 0.95), col: blue, thickness: 1.2pt)
  content((9.7, 1.2), small[write])
  arrow((10.8, 0.4), (8.6, 0.4), col: green, dashed: true)
  content((9.7, 0.15), small[request])

  arrow((6.4, 3.0), (6.4, 1.4), col: ink)
  content((6.3, 2.2), small[configure \ and start, once], anchor: "east")
  arrow((7.6, 1.4), (7.6, 3.0), col: red, dashed: true)
  content((7.7, 2.2), small[HT / TC \ interrupts], anchor: "west")
  arrow((5.4, 3.6), (1.6, 3.6), (1.6, 1.4), col: ink)
  content((3.5, 3.85), small[prepares the data])
})

// One lane per mode: what the stream reads over time, and where HT and TC fire.
#let dma-modes = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let bw = 2.4  // width of one pass over a buffer
  let lane(y, label, blocks, note) = {
    content((-0.2, y + 0.3), fig-text[*#label*], anchor: "east")
    for (i, (txt, fill, col)) in blocks.enumerate() {
      let x = i * bw
      rect((x, y), (x + bw, y + 0.6), fill: fill, stroke: 0.6pt + col)
      content((x + bw / 2, y + 0.3), small[#txt])
      // HT and TC markers above each pass.
      if txt != [] {
        line((x + bw / 2, y + 0.6), (x + bw / 2, y + 0.85), stroke: 0.6pt + red)
        content((x + bw / 2, y + 1.0), text(size: 6pt, fill: red)[HT])
        line((x + bw, y + 0.6), (x + bw, y + 0.85), stroke: 0.6pt + red)
        content((x + bw, y + 1.0), text(size: 6pt, fill: red)[TC])
      }
    }
    content((blocks.len() * bw + 0.2, y + 0.3), small[#note], anchor: "west")
  }
  let a = ([buffer A], blue-fill, blue)
  let b = ([buffer B], amber-fill, amber)
  let off = ([], white, white)

  lane(3.2, [Normal], (a,), [stream disables itself: one pass, then stop])
  lane(1.6, [Circular], (a, a, a), [count and address reload: the same buffer, forever])
  lane(0, [Double buffer], (a, b, a), [alternates between two buffers at each TC])

  arrow((0, -0.45), (3 * bw, -0.45), col: grey)
  content((3 * bw / 2, -0.7), small[time])
})

// A timer DMA burst: one update request, several registers written.
#let dma-burst = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  // Buffer in memory: one entry of three words.
  content((1.2, 3.65), fig-text[*Memory: entry k*])
  let words = ([ARR value], [0], [CCR1 value])
  for (i, w) in words.enumerate() {
    let y = 2.9 - i * 0.7
    rect((0, y), (2.4, y + 0.6), fill: blue-fill, stroke: 0.6pt + blue)
    content((1.2, y + 0.3), small[word #i: #w])
  }

  // DMA and DMAR.
  box-node((4.0, 1.7), (6.2, 2.7), [*DMA stream* \ 3 transfers], bg: grey-fill, st: 0.8pt + grey)
  box-node((7.6, 1.7), (9.4, 2.7), [`TIMx_DMAR`], bg: white, st: 0.8pt + ink)
  arrow((2.4, 2.2), (4.0, 2.2), col: blue, thickness: 1.1pt)
  arrow((6.2, 2.2), (7.6, 2.2), col: blue, thickness: 1.1pt)

  // Timer registers reached through DMAR.
  content((12.1, 3.65), fig-text[*Timer registers*])
  let regs = ([`ARR` (0x2C)], [`RCR` (0x30)], [`CCR1` (0x34)])
  for (i, r) in regs.enumerate() {
    let y = 2.9 - i * 0.7
    rect((10.8, y), (13.4, y + 0.6), fill: green-fill, stroke: 0.6pt + green)
    content((12.1, y + 0.3), small[#r])
    arrow((9.4, 2.2), (10.8, y + 0.3), col: green)
  }

  // Configuration and trigger.
  box-node((7.2, -0.5), (9.8, 0.8), [`TIMx_DCR` \ `DBA` = `ARR` \ `DBL` = 3 transfers], bg: white, st: 0.6pt + grey)
  arrow((8.5, 0.8), (8.5, 1.7), col: grey, dashed: true)
  box-node((3.6, -0.2), (6.6, 0.8), [update event \ (one DMA request)], bg: white, st: 0.6pt + green)
  arrow((5.1, 0.8), (5.1, 1.7), col: green, dashed: true)
})
