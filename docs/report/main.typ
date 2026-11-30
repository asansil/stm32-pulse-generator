// Technical report of the pulse_generator library.
// Build from the repository root:
//   typst compile --root docs/report docs/report/main.typ build/report/STM32_Pulse_Generator.pdf

#import "template.typ": *

#show: report.with(
  title: "STM32 Pulse Generator",
  subtitle: [A HAL-independent C library that generates exact pulse trains from a hardware timer fed by circular DMA],
  author: "Andrés Sánchez Silva",
  date: "November 2026",
  version: "2.0.0",
  keywords: (
    "STM32",
    "hardware timer",
    "PWM",
    "DMA",
    "circular buffer",
    "pulse generation",
    "embedded C",
    "hardware abstraction",
    "host testing",
  ),
  abstract: [
    `pulse_generator` is a C99 library that drives an output pin with pulse trains: an exact
    number of pulses at a fixed frequency, a frequency that can change on the fly, or an
    arbitrary sequence of pulses at instants chosen by the caller. It does not know what the
    pulses are for. Version 2 is a rewrite whose goals were independence from any vendor HAL,
    non-blocking operation, several instances in one firmware, and a core that can be tested on
    a PC without hardware.

    Every output is one hardware timer in PWM mode whose period (ARR) and compare (CCR) preload
    registers are rewritten at every update event by a circular DMA stream. The library fills a
    buffer of timer cycles, called entries, and refills half of it at each half-transfer or
    transfer-complete interrupt, so the CPU works per buffer entry rather than per pulse edge. A
    configurable window bounds how long any entry lasts, and periods longer than that are split
    across several entries. This bounds the latency of every change at any pulse rate and
    removes the low-frequency limit of a 16-bit counter. The three generation modes (fixed count,
    continuous and scheduled) differ only in what fills the buffer.

    The hardware is reached through six function pointers that the integrator implements. All
    timing arithmetic stays in the library, where 175 host tests exercise it against a simulated
    timer and DMA stream that records the pin's edges. On an STM32F407 Discovery board, measured
    with a logic analyser, the library produced exact pulse counts, periods and widths in every
    case, frequency changes reached the pin within their bound, and the refill cost was about
    145 CPU cycles per entry in a Release build: 1.1 to 1.7 % of the CPU in the examples, with up
    to 750 kHz sustained. This report explains how the library works, why it was designed this
    way, and how it was verified.
  ],
)

#include "chapters/01-introduction.typ"
#include "chapters/02-background.typ"
#include "chapters/03-design.typ"
#include "chapters/04-results.typ"
#include "chapters/05-back.typ"
