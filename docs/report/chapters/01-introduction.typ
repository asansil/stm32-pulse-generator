#import "../template.typ": *

= Introduction <sec:intro>

== Purpose and scope <sec:scope>

The library has a single responsibility: generating pulses on a pin. It knows nothing about what
those pulses drive. A stepper motor driver, a pulse-counting input of another device, a test
stimulus or a closed control loop that computes its pulses at every control tick are all
applications built on top of it, and decisions such as which pin carries the pulses, what a
pulse means and which mode suits a given task belong to the code that uses it. Keeping that
boundary is what lets the same library serve all of them.

Three ways of generating pulses are offered (@sec:modes):

- *Fixed count*: exactly $N$ pulses at a fixed frequency, stopping by itself.
- *Continuous*: pulses at a frequency that can be changed while running, until told to stop.
- *Scheduled*: an arbitrary sequence of pulses, each given as the interval since the previous
  one, streamed through a queue so that a long sequence never has to fit in memory.

== Requirements <sec:requirements>

@tab:requirements lists the requirements the rewrite started from. @sec:req-evidence comes back
to each one and points to the mechanism that meets it and to the evidence.

#figure(
  table(
    columns: (auto, auto, 1fr),
    ..th[ID][Requirement][Detail],
    [F1], [Fixed count mode], [Exactly $N$ pulses at a fixed frequency, non-blocking; stops by itself and reports the end.],
    [F2], [Continuous mode], [Pulses until stopped; the frequency can be updated on the fly without stopping the train or losing the count.],
    [F3], [Scheduled mode], [Pulses at caller-chosen instants over a sequence of any length, fed while it plays.],
    [F4], [Bounded latency], [A window configured at initialisation bounds the time from "the library has the data" to "the pulse is on the pin", at any rate.],
    [F5], [Pulse shape], [50 % duty or a fixed high time.],
    [F6], [Introspection], [A pulse counter that can be read and reset, and a notification at the end of a movement.],
    [F7], [Multi-instance], [Several independent outputs in one firmware.],
    [N1], [HAL independence], [No vendor header in the library; all hardware access through a table of function pointers.],
    [N2], [Non-blocking], [No function waits on a peripheral.],
    [N3], [Host-testable], [All the logic can be tested with `ctest` on a PC, against a simulated platform.],
    [N4], [Low CPU load], [No interrupt per pulse or per edge.],
  ),
  caption: [Requirements of the library. F: functional, N: non-functional.],
) <tab:requirements>

== From v1 to v2 <sec:v1-v2>

The first version of the library, tagged
#link("https://github.com/asansil/stm32-pulse-generator/releases/tag/v1.0.0")[v1.0.0], called the
STM32 HAL directly and generated pulses with a timer channel in output-compare toggle mode
(@sec:oc-toggle). Version 2 was rewritten from scratch against the requirements above. It drives
the output in PWM mode instead, with the timer's registers reloaded by DMA, through a single
engine shared by every mode (@sec:engine). The reasons for each of those choices are given where
the mechanism is described, in the _design decision_ boxes of @sec:design.

#note[Conventions][
  - A *tick* is one count of the timer, after its prescaler. Every time the library emits is a
    whole number of ticks. The examples run the timer at 84 MHz, so one tick is about 11.9 ns.
  - A *movement* is one run of pulses, from a start call until it ends or is stopped.
  - An *entry* is one timer cycle: the period and compare values that the DMA writes into the
    timer at one update event (@sec:entries).
  - $N$ is the number of entries in the DMA buffer and $S$ the longest entry, in ticks
    (@sec:window).
  - Function and type names drop the `pulse_generator_` prefix when the context is clear:
    `start_fixed_count()` stands for `pulse_generator_start_fixed_count()`.
  - The authoritative contract of every function, hook, event and configuration field is the
    Doxygen documentation in `include/pulse_generator.h`. This report explains it and does not
    repeat every detail. The spreadsheet `docs/PulseGen.xlsx` computes, for a given clock and
    configuration, the quantities defined here and checks whether the library will accept them.
]
