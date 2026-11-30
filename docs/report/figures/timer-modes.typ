// Output compare toggle and PWM mode 1 over the same counter: clock, CNT and
// the channel output, aligned tick by tick. ARR = 5, CCR = 3.

#import "style.typ": *

#let arr = 5
#let ccr = 3
#let n = 12
#let w = 0.78
#let cnt = range(n).map(i => calc.rem(i, arr + 1))

#let timing(output, title, events) = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let x-end = n * w
  let h = 0.27

  // Row labels.
  content((-0.25, 3.55), fig-text[CK_CNT], anchor: "east")
  content((-0.25, 2.0), fig-text[CNT], anchor: "east")
  content((-0.25, 0.25), fig-text[#title], anchor: "east")

  // Clock.
  clock(n, y0: 3.35, amp: 0.4, w: w)

  // Counter staircase with ARR and CCR references.
  let y0 = 1.3
  line((0, y0 + arr * h), (x-end, y0 + arr * h), stroke: guide)
  line((0, y0 + ccr * h), (x-end, y0 + ccr * h), stroke: guide)
  content((x-end + 0.1, y0 + arr * h), small[ARR = #arr], anchor: "west")
  content((x-end + 0.1, y0 + ccr * h), small[CCR = #ccr], anchor: "west")
  line((0, y0), (x-end, y0), stroke: thin)
  staircase(cnt, y0: y0, h: h, w: w)
  for (i, v) in cnt.enumerate() {
    content((i * w + w / 2, y0 + v * h + 0.12), text(size: 6.5pt)[#v])
  }

  // Output.
  line((0, 0), (x-end, 0), stroke: thin)
  wave(output, y0: 0, amp: 0.5, w: w)

  // Event markers: (tick, label, colour).
  for (t, lbl, col) in events {
    line((t * w, -0.15), (t * w, 3.95), stroke: (paint: col, thickness: 0.6pt, dash: "dotted"))
    content((t * w, -0.35), text(size: 6.5pt, fill: col)[#lbl])
  }
})

#let toggle-output = {
  let level = 0
  let out = ()
  for v in cnt {
    if v == ccr { level = 1 - level }
    out.push(level)
  }
  out
}

#let pwm-output = cnt.map(v => if v < ccr { 1 } else { 0 })

#let toggle-figure = timing(toggle-output, [OCxREF (toggle)], (
  (ccr, [match: toggle], red),
  (ccr + arr + 1, [match: toggle], red),
))

#let pwm-figure = timing(pwm-output, [OCxREF (PWM 1)], (
  (0, [update], green),
  (ccr, [match: low], red),
  (arr + 1, [update: high], green),
  (ccr + arr + 1, [match: low], red),
  (n, [update], green),
))
