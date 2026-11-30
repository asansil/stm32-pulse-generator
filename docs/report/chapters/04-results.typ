#import "../template.typ": *

= Results <sec:results>

== Host tests <sec:res-host>

The 175 host tests of @tab:tests pass locally and in CI. The library compiles without warnings
under `-Wall -Wextra -Wpedantic -Wconversion`, and the tests and CI build with warnings treated
as errors. The three example projects build with the `arm-none-eabi-gcc` 14.3 toolchain of
#link("https://www.st.com/en/development-tools/stm32cubeclt.html")[STM32CubeCLT 1.22.0].

== Bench setup <sec:bench>

All hardware results come from an STM32F407G-DISC1 Discovery board @um1472 at 168 MHz:

- *Output.* TIM4 channel 1 on PD12, which also drives the board's LED LD4, fed by DMA1 stream 6.
- *Configuration.* Tick of 84 MHz (`PSC` = 0), 32 entries, a 2 ms window (entries of at most
  5250 ticks, 62.5 µs) and a minimum entry of 500 ns.
- *Instrument.* A 24 MHz logic analyser.
- *Markers.* The examples drive spare pins as markers: PD13 around each movement or change, PD14
  on `EVENT_LOW_WATERMARK`, and PD15 high around each `notify_dma_*()` call.
- *Builds.* Debug (`-O0`) unless stated otherwise. Release is `-Os`; the Release measurements
  added `-g3` so that the debugger could read the statistics, which does not change the generated
  code.

The figures below come from the final validation run on the reviewed code, which repeated the
measurements taken as each mode was brought up. Every measured period carries an offset of about
80 to 100 ppm, present in the earlier runs too: it comes from the analyser's clock against the
board's crystal, not from the library.

== Fixed count <sec:res-fixed>

The fixed-count example runs six cases in a loop (@tab:res-fixed). Over 36 movements there were
no underruns and no notification errors, and every status was OK.

#figure(
  table(
    columns: (1fr, auto, auto, auto, auto, auto, auto),
    ..th[Case][Pulses][Period][High][Start][End][End − last low time],
    [1 kHz × 10, half period], [10], [999.917 µs], [500 µs], [173.3 µs], [1381.3 µs], [881 µs],
    [1 kHz × 10, 10 µs width], [10], [999.917 µs], [10 µs], [173.9 µs], [1870.7 µs], [881 µs],
    [1 kHz × 10, 100 µs width], [10], [999.917 µs], [100 µs], [174.0 µs], [1781.2 µs], [881 µs],
    [25 kHz × 1000, half period], [1000], [40 µs], [20 µs], [201.9 µs], [1401.2 µs], [1381 µs],
    [25 kHz × 1000, 10 µs width], [1000], [40 µs], [10 µs], [203.6 µs], [1411.6 µs], [1382 µs],
    [20 Hz × 10, half period], [10], [49.995 ms], [24.998 ms], [174.2 µs], [25.879 ms], [879 µs],
  ),
  caption: [Fixed-count example, Debug build. Start: from the PD13 marker to the first rise.
    End: from the last fall to COMPLETE.],
) <tab:res-fixed>

- *Waveform.* Counts, periods and high times were exact. A 1 kHz period is split into 16
  entries and a 20 Hz period into 800, and neither split shows on the pin. The 100 µs pulse
  spans two 62.5 µs entries with no notch at the boundary (@fig:split).
- *End.* Once the low time of the last period is subtracted, COMPLETE arrives within one window
  (2 ms) of the end of the last period, whatever the pulse shape. The value depends only on where
  the final refill falls.
- *Start.* From the call to the first pulse took 174 to 204 µs in Debug. That time covers
  `set_pulse_shape()`, the platform reads, filling both halves of the buffer (32 periods at
  25 kHz, against 2 at 1 kHz) and the priming period. The equivalent start in the scheduled
  example drops from about 100 µs in Debug to 26 µs in Release (@sec:cpu).

== Continuous: frequency changes <sec:res-continuous>

The continuous example cycles 1 kHz → 5 kHz → 25 kHz → 20 Hz, changing every 2025 ms with
`set_frequency()` called from the main loop, and toggles PD13 just before each call. Every frequency
had the exact period and 50 % duty, every transition was clean (the last old period whole, no
pulse cut, merged or added), and the pulse count carried on across the changes.

#figure(
  table(
    columns: (auto, auto, auto, 1fr),
    ..th[Change][Final run][Earlier run][Bound],
    [1 → 5 kHz], [1.209 ms], [1.214 ms], [Window + rest of a 1 ms period],
    [5 → 25 kHz], [1.009 ms], [1.213 ms], [Window + rest of a 200 µs period],
    [25 kHz → 20 Hz], [0.976 ms], [1.211 ms], [Window],
    [20 Hz → 1 kHz], [25.975 ms], [25.96 ms], [Window + rest of a 50 ms period],
  ),
  caption: [Latency of a frequency change, from the PD13 marker to the first rise of the new
    period, in two runs on the board.],
) <tab:res-continuous>

Every change stayed within its bound (@fig:latency). The first three are around one
millisecond: a change waits for the next refill and then for the half already written and the
two entries already in the timer to play, between one and two half-buffers of entries plus two. The last one is dominated by the 50 ms period in
progress (@fig:set-frequency).

The two runs differ because of a phase effect, not a change in behaviour:

- *Phase lock.* The SysTick that times the changes and TIM4 share one crystal, so the instant of
  each change relative to the stream repeats every cycle, and each measurement repeats exactly.
- *Why the values moved.* The start of a movement took a few microseconds longer in the final
  run, which moved the offset between the millisecond tick and the stream, so the changes landed
  elsewhere in the refill cycle.
- *Lesson for bench tests.* A test that times changes from the same clock as the timer sees a
  single phase. With a step of 2000 ms, for instance, the 20 Hz case always landed just before a
  period boundary and never showed its worst case; the 2025 ms step was chosen to avoid that.

== Scheduled <sec:res-scheduled>

The scheduled example runs four phases in a loop, with a queue of 64 events and a low watermark
of 16:

- *A, known sequence.* Ten precomputed intervals, queued, then finish, then start. Every rise and
  high time landed where @sec:src-scheduled predicts; COMPLETE.
- *B, streamed ramp.* A trapezoidal profile at 10 000 pulses/s², cruising at 5 kHz, computed in
  the main loop while it plays: exactly 7500 pulses, a smooth ramp, no LOW_WATERMARK; COMPLETE.
- *C, stalled producer.* As B, but the producer stops mid-cruise. The movement played 3750
  pulses and then cut cleanly with the pin low. LOW_WATERMARK fired once, 4.388 ms before the
  last pulse, and UNDERRUN came 1290 µs after the last fall: after the end of its 200 µs period,
  within one window.
- *D, latency.* A 5 kHz train with the producer keeping 12 events pending and one 1 ms interval
  every 500 pulses, queued right after a PD13 toggle. From the toggle to the rise of that pulse
  took between 3.2 and 3.8 ms (@fig:latency).

The latency of phase D is not a constant: successive marks read 3819, 3700, 3427, 3234, 3820 and
3625 µs.

- *Composition.* A refill takes 4 events (16 entries of 50 µs), and the main loop puts 4 back
  right after, one by one. A mark therefore has 8 to 11 events ahead of it, 1.6 to 2.2 ms of
  queue, plus up to 1.7 ms of buffer: the 32 entries of 50 µs and the two in the timer.
- *Why it cycles.* The 1 ms interval takes 16 entries instead of 4, which shifts the batches by
  three events, so the next mark lands one slot earlier: a cycle of four values 200 µs apart.
- *Open point.* One value, 3700 µs, sits 100 µs off that cycle and is not explained.

The bound is the 12 events of queue plus the buffer's $(N + 2) dot S$: 2.4 + 2.125 ms. LOW_WATERMARK also fired at the start of
every phase D, as expected: 12 pending is below the watermark of 16, and the event is
edge-triggered.

== CPU cost <sec:cpu>

The cost of the engine was measured with the Cortex-M4 cycle counter (DWT `CYCCNT`) around each
`notify_dma_*()` call in the scheduled example, phase by phase (@tab:cpu).

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto, auto),
    ..th[Phase][Pulses][Refills][Longest refill (cycles)][Cycles per pulse][CPU load][Start (cycles)],
    [A], [10], [15], [2235 / 9445], [2793 / 11 754], [1.1 % / 4.6 %], [4398 / 17 378],
    [B], [7500], [2345], [2323 / 9893], [709 / 2988], [1.5 % / 6.6 %], [4297 / 16 843],
    [C], [3750], [1166], [2382 / 10 034], [706 / 2973], [1.5 % / 6.6 %], [4296 / 16 842],
    [D], [10 000], [2517], [2373 / 10 035], [585 / 2473], [1.7 % / 7.2 %], [4736 / 19 591],
  ),
  caption: [CPU cost of the scheduled example, Release (`-Os`) / Debug (`-O0`).],
) <tab:cpu>

- *Per entry, not per pulse.* A refill of 16 entries costs about 2300 cycles in Release, roughly
  145 cycles (0.86 µs) per entry, and about 590 cycles per entry in Debug: Release is about 4.2
  times cheaper. At 5 kHz a 200 µs period is 4 entries, which explains the cost per pulse.
- *The floor.* Entries never last more than 62.5 µs, so even with almost no pulses the engine
  refills 16 000 entries per second: about 2.3 million cycles per second, 1.4 % of the CPU at
  168 MHz in Release. Phase A, with ten pulses, sits on it. A 5 ms window would bring the floor to
  about 0.6 %, at the price of latency.
- *Longest interrupt.* A refill holds the CPU for about 2380 cycles, 14 µs, in Release (13 µs on
  the PD15 marker), and about 56 µs in Debug, at the DMA stream's priority. Other
  latency-sensitive interrupts should take this into account.
- *Start.* Filling the whole buffer and starting the stream takes about 4300 cycles, 26 µs, in
  Release.

An earlier implementation of the scheduled mode raised one compare interrupt per edge and cost
about 1150 cycles per pulse at 5 kHz in Debug. Compared with it, measured in Debug, the DMA engine
is dearer at low rates and cheaper at high ones: below about 8 kHz the interrupt-per-edge engine
was cheaper; between 8 and 16 kHz, with two entries per period, the two are about even; above
16 kHz, with one entry per period, the DMA engine costs half as much, and it keeps working up to
200 kHz, where the interrupt-per-edge engine had long given up. That engine was removed before it
could be measured in Release, so the Release break-even point is unknown.

== Hardware limits <sec:hw-limits>

Two limits come not from the library but from the hardware and the CPU, and both were measured.

*Shortest entry (burst limit).* Each entry's DMA burst must land before the next update event.
Movements of 10 pulses, one entry per period and short enough to fit in the initial fill, were
played at rising frequencies (@tab:burst). More than 10 edges means an entry was replayed. The
library's own count read 10 in every case: it follows the stream position and cannot see a replay
(@sec:counting).

#figure(
  table(
    columns: (auto, 1fr, auto),
    ..th[Frequency][Entry length][Edges seen],
    [1, 2, 3 MHz], [84, 42, 28 ticks (1000, 500, 333 ns)], [10],
    [4 MHz], [21 ticks (250 ns)], [14],
    [6 MHz], [14 ticks (167 ns)], [20],
  ),
  caption: [Burst limit on the F407 (Debug).],
) <tab:burst>

The examples therefore use `min_entry_ns` = 500, 1.5 times the shortest entry that worked, which
caps the frequency at 2 MHz.

*Sustained rate (refill limit).* With one entry per period, the CPU must refill half a buffer
within the time the other half plays. Movements of 10 000 pulses in Release give the results of
@tab:sustained; in Debug the limit lay between 200 and 300 kHz.

#figure(
  table(
    columns: (auto, auto, auto, auto),
    ..th[Frequency][Entry][Pulses][Result],
    [200, 300, 500, 750 kHz], [5, 3.33, 2, 1.33 µs], [10 000], [COMPLETE],
    [1 MHz], [1 µs], [175], [UNDERRUN],
    [1.2 MHz], [0.83 µs], [144], [UNDERRUN],
    [1.5 MHz], [0.67 µs], [72], [UNDERRUN],
    [2 MHz], [0.5 µs], [91, the last one cut short], [UNDERRUN],
  ),
  caption: [Sustained rate on the F407, Release, 10 000-pulse movements.],
) <tab:sustained>

The failures happened exactly as designed: a refill came late after a few halves, the output
stopped at once with the pin low, and the pulse in progress was cut short, as the 2 MHz case
shows. Nothing was replayed. For users this means that `min_entry_ns` = 500 accepts frequencies
up to 2 MHz, but above about 750 kHz only movements that fit in the initial fill (32 entries) are
safe. A bigger buffer does not help, since it absorbs latency, not throughput.

== Footprint <sec:footprint>

Built with GCC 14.3 at `-Os` for the Cortex-M4, the library takes about 2.3 KB of flash and the
utilities about 0.5 KB. Each instance takes 192 bytes of RAM. Each output also needs the caller's
DMA buffer of `entries` × `words_per_entry` × 4 bytes, 384 bytes for 32 entries on channel 1, and
in scheduled mode the caller's queue adds 4 bytes per slot.

== Requirements against evidence <sec:req-evidence>

@tab:evidence closes the loop with the requirements of @tab:requirements.

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    ..th[ID][Mechanism][Evidence],
    [F1], [Fixed-rate source with carried remainder; COMPLETE from the refill that finds the source dry and both halves padded.], [`test_fixed_count`, `test_engine`; six board cases exact (@tab:res-fixed).],
    [F2], [`set_frequency()` stores one word, taken where the next period starts; counting unaffected.], [`test_continuous`; board cycle with clean transitions and continuous count (@tab:res-continuous).],
    [F3], [SPSC queue over caller memory, one event per period, one event of look-ahead.], [`test_scheduled`; phases A–D on the board.],
    [F4], [Every entry ≤ $S$ = window / $N$, so the buffer delays any change by at most $(N + 2) dot S$.], [`test_continuous` (change within one window); latencies on the board (@fig:latency).],
    [F5], [`HALF_PERIOD` and `FIXED_WIDTH`, laid across split entries.], [`test_pulse_shape`, `test_engine`; 10 µs and 100 µs measured exactly.],
    [F6], [Count from the stream position; single callback with COMPLETE, LOW_WATERMARK, UNDERRUN.], [`test_engine` (count at arbitrary positions); count matched on the board.],
    [F7], [Caller-allocated instances, stateless ops table, per-output `hw`.], [`test_multi_instance`. On the board only one output was exercised.],
    [N1], [The library includes only standard headers; six hooks.], [The library builds on the host and for the target from the same sources.],
    [N2], [All functions return immediately; the work happens in the stream interrupt.], [API contract; no wait loops in `src/`.],
    [N3], [Mock platform with a pin timeline.], [175 tests in CI.],
    [N4], [One interrupt per half buffer.], [Refills per movement (@tab:cpu); load 1.1–1.7 % in Release.],
  ),
  caption: [Requirements, the mechanism that meets them, and the evidence.],
) <tab:evidence>

All requirements are met. F7 is the only one verified on the host alone: running two outputs at
once on the board was not exercised.

== Limitations and future work <sec:limitations>

- *Sustained rate.* Every entry costs a refill, so with one entry per period the rate is capped by
  the CPU: about 750 kHz on the F407 in Release. Beyond that, only movements that fit in the
  initial fill are safe.
- *Minimum entry.* The burst limit is a property of each board and must be measured; 250 ns
  already fails on the F407.
- *Bounded, not zero, latency.* Changes take effect within one window plus two entries, plus the
  rest of a split period for frequency changes, and the end of a movement is reported up to one window after its
  last period.
- *A refill floor.* The engine refills at least $N$ entries per window even with no pulses: about
  1.4 % of the CPU in the examples' Release build.
- *One timer and one DMA stream per output*, driven by the timer's update request. A
  microcontroller without a timer whose period and compare registers can be reloaded by DMA is
  not supported; a software fallback that toggles a GPIO was considered and left out, since its
  timing could not match the rest of the library.
- *One platform validated.* Only the STM32F407 has been validated, with one output at a time.
  Other microcontrollers need their own port.
- *Output level at reset.* The pin floats until the firmware configures it, so an output whose
  receiver must not see a spurious edge needs an external pull resistor (@sec:pin-at-reset).
- *Callback in interrupt context.* The event callback runs inside the refill, so it must be short
  and may call only the three queue functions on its own instance.

Future work:

- *Synchronised starts across outputs.* With one timer per output there is no shared counter to
  start from. An armed start on each output plus a common hardware trigger (`TRGO`/`ITR` from a
  master timer), implemented in the platform, would remove that limit.
- *Holding the time base on a dry queue.* For a closed loop, "no events this tick" could mean
  "rate zero" rather than an underrun, by writing empty entries until events arrive again.
- *Release comparison with an interrupt-per-edge engine*, to find the break-even point in an
  optimised build.
- *Build wiring of the examples.* The examples list the library's source files themselves; using
  `add_subdirectory()` and linking the `pulse_generator` target would keep the source list in one
  place.
