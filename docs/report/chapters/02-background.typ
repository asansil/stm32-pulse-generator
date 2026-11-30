#import "../template.typ": *
#import "../figures/timer-modes.typ": toggle-figure, pwm-figure
#import "../figures/dma.typ": dma-concept, dma-modes, dma-burst

= Technical background <sec:background>

This chapter covers only what the library relies on: how a general-purpose timer turns register
values into a waveform, and how a DMA stream can keep feeding it without the CPU. Register names
are those of the STM32F4 reference manual @rm0090; other STM32 families share the same timer and
differ mainly in their DMA controller.

== General-purpose timers <sec:timers>

@fig:timer-block shows the structure of a general-purpose timer. Three blocks matter here: the
prescaler that sets how fast the counter advances, the counter with its auto-reload register,
and the capture/compare channels that drive the outputs.

#figure(
  kind: image,
  placeholder(height: 7cm)[
    General-purpose timer block diagram (TIM2 to TIM5) \
    from the reference manual RM0090, section "General-purpose timers (TIM2 to TIM5)". \
    Expected file: `figures/rm0090-tim2-5-block-diagram.png`
  ],
  caption: [Block diagram of a general-purpose timer (TIM2 to TIM5), from @rm0090.],
) <fig:timer-block>

=== Clock and prescaler <sec:prescaler>

The timer is clocked from the APB bus it sits on.#footnote[On the STM32F4, when the APB
prescaler is not 1 the timers on that bus receive twice the bus clock @rm0090. On the F407 at
168 MHz, APB1 runs at 42 MHz and the timers on it at 84 MHz.] Its prescaler register `PSC`
divides that clock, $f_"CK_PSC"$, by `PSC` + 1 to give the counter clock:

$ f_"CK_CNT" = f_"CK_PSC" / ("PSC" + 1) $ <eq:prescaler>

One period of $f_"CK_CNT"$ is a *tick*. The examples use `PSC` = 0, so the counter advances
84 million times per second.

=== Counter, period and compare <sec:counter>

Three registers define what the timer does:

- `CNT`, the *counter*, increments by one at every tick.
- `ARR`, the *auto-reload register*, is where it stops counting up. In upcounting mode `CNT`
  runs from 0 to `ARR`, then wraps to 0 and raises an *update event* (UEV). One counter cycle
  therefore lasts `ARR` + 1 ticks.
- `CCRx`, the *capture/compare register* of channel _x_, is compared with `CNT` at every tick.
  When they match, the channel's output logic reacts according to its output mode
  (@sec:output-modes).

TIM2 and TIM5 have 32-bit counters; the others have 16-bit counters, which limits a counter
cycle to 65 536 ticks, 780 µs at 84 MHz.

*Preload and update events.* With the auto-reload preload bit `ARPE` and the channel's compare
preload bit `OCxPE` set, a write to `ARR` or `CCRx` goes into a shadow (preload) register and
only becomes active at the next update event. A period and its compare value therefore change
together, at a cycle boundary, never in the middle of one. Setting the `UG` bit forces an update
event by software, which loads the preload registers at once and resets the counter. The `URS`
bit restricts which update events raise an interrupt or a DMA request.

=== Output modes <sec:output-modes>

Each channel's output-compare mode field `OCxM` selects how the reference signal `OCxREF`,
which drives the pin, reacts to the counter. Besides the forced modes, which hold `OCxREF`
inactive (low) or active (high) whatever the counter does, two modes generate pulses and are
the ones this library has used.

==== Output compare, toggle mode <sec:oc-toggle>

In toggle mode, `OCxREF` changes state every time `CNT` matches `CCRx` (@fig:oc-toggle). With
a fixed `CCRx`, that happens once per counter cycle, so the output is a square wave of half the
cycle frequency, $f_"out" = f_"CK_CNT" slash (2 ("ARR" + 1))$.

#figure(
  toggle-figure,
  caption: flex-caption[Output compare in toggle mode, with `ARR` = 5 and `CCR` = 3: the output
    changes state at every match, so one output period takes two counter cycles.][Output
    compare in toggle mode],
) <fig:oc-toggle>

The first version of the library used this mode with a free-running counter: at each match an
interrupt advanced `CCRx` by half a period, so the time between matches, not `ARR`, set the
frequency. Every pulse cost two interrupts, and a compare value written after the counter had
already passed it left the output silent for a whole counter wrap.

==== PWM mode 1 <sec:pwm1>

In PWM mode 1, upcounting, `OCxREF` is high while `CNT` < `CCRx` and low otherwise
(@fig:pwm1). The rising edge comes at the update event, when the counter wraps to 0; the falling
edge comes when the counter reaches `CCRx`. `ARR` sets the period and `CCRx` the high time, and
@tab:pwm1 lists the three cases the library uses.

#figure(
  pwm-figure,
  caption: flex-caption[PWM mode 1 with `ARR` = 5 and `CCR` = 3: high for three ticks of every
    six-tick cycle. Each period starts high at an update event and falls when the counter
    reaches `CCR`.][PWM mode 1],
) <fig:pwm1>

#figure(
  table(
    columns: (auto, 1fr),
    ..th[Compare value][Output during the counter cycle],
    [`CCR` = 0], [Low throughout: no pulse.],
    [0 < `CCR` ≤ `ARR`], [High from the start of the cycle, falls when the counter reaches `CCR`.],
    [`CCR` > `ARR`], [High throughout.],
  ),
  caption: [PWM mode 1, upcounting: the output over one counter cycle @rm0090.],
) <tab:pwm1>

Together with preload, PWM mode 1 describes a whole period with two numbers that switch at the
same instant. That is the property the library builds on (@sec:engine).

*Output stage.* The `CCxE` bit enables the channel's output stage. With `CCxE` = 0 the output
buffer is off and nothing drives the line, a point @sec:pin-at-reset returns to.

== Direct memory access <sec:dma>

=== What DMA does <sec:dma-concept>

A DMA (direct memory access) controller moves data between memory and peripherals without the
CPU executing a load and a store for each item. The CPU configures a transfer once (source,
destination, item size and count) and starts it. From then on the peripheral asks for each item
with a DMA _request_, the controller moves it over the bus, and the CPU is only interrupted at
the points it asked to be told about, typically halfway through and at the end of the transfer
(@fig:dma-concept).

#figure(
  dma-concept,
  caption: flex-caption[The CPU prepares the data and configures the DMA once; afterwards the
    peripheral's requests drive the transfers, and the CPU hears only the half-transfer (HT)
    and transfer-complete (TC) interrupts.][CPU, DMA controller, memory and peripheral],
) <fig:dma-concept>

On the STM32F4 there are two DMA controllers with eight _streams_ each. A stream serves one of
several peripheral requests, selected by a channel number: the update request of TIM4, for
instance, is DMA1 stream 6, channel 2 @rm0090. A stream counts the items left in its transfer in
its `NDTR` register, which is how software can tell how far it has got.

=== Stream modes <sec:dma-modes>

What happens when the count reaches zero depends on the stream's mode (@fig:dma-modes)
@an4031:

- *Normal mode.* The stream raises TC and disables itself. One buffer is transferred once; any
  further transfer needs the CPU to configure and start the stream again.
- *Circular mode.* The stream reloads its count and address and starts again from the first
  item, indefinitely. With HT raised at the middle of the buffer and TC at its end, a program
  that rewrites whichever half the stream has just left can keep the stream fed forever. The
  count cannot be changed while the stream runs: resizing the buffer means stopping it.
- *Double-buffer mode.* The stream alternates between two memory buffers, switching at each TC,
  and the address of the buffer not in use may be changed while it runs. It implies circular
  operation. It exists on the DMA controllers of the F2, F4 and F7 families @an4031, but not on
  simpler ones such as that of the STM32G0.

#figure(
  dma-modes,
  caption: flex-caption[The three stream modes: a transfer that ends, one that repeats the same
    buffer, and one that alternates between two buffers.][DMA stream modes],
) <fig:dma-modes>

=== DMA and timers <sec:dma-timers>

DMA is often associated with communication peripherals, which move streams of bytes, but any
peripheral that raises DMA requests can use it. A timer raises them on its update event and on
its compare events. A DMA stream triggered by the update event can therefore write new values
into the timer's registers once per counter cycle, so that every cycle can have its own period
and compare value without any CPU involvement: the CPU only needs to keep the buffer ahead of
the stream.

=== Timer DMA burst <sec:dma-burst>

A plain DMA transfer writes one item per request into one fixed address. A general-purpose
timer can instead turn one request into a _burst_ of several transfers, through two registers
(@fig:dma-burst) @rm0090 @an4776:

- `TIMx_DCR` holds the burst's base register (`DBA`, as an offset from the timer's first
  register) and its length (`DBL`, the number of transfers).
- `TIMx_DMAR` is a window onto the timer's registers: the DMA writes every word of the burst to
  this one address, and the timer routes the _i_-th word to the register at `DBA` + _i_.

#figure(
  dma-burst,
  caption: flex-caption[A timer DMA burst from `ARR`, three transfers long: one update request
    writes the period, the repetition counter and the compare value of channel 1
    together.][Timer DMA burst],
) <fig:dma-burst>

A single update request can thus rewrite `ARR` and `CCRx` together, which is the technique ST's
general-purpose timer cookbook proposes for arbitrary waveforms @an4776. The burst covers
consecutive registers, so a burst that starts at `ARR` also writes everything up to the
channel's own compare register: `ARR`, `RCR`, `CCR1` and so on. `RCR`, the repetition counter,
is reserved on TIM2 to TIM5 and ignores the write.

== Related approaches to timed pulse generation <sec:related>

Producing pulses at precise, changing instants is a common need, and established projects solve
it in different ways. Most of them come from motion control, where each pulse is a motor step,
but the timing problem is the same for any pulse train:

- *Interrupt per pulse.* Klipper computes pulse times on a host computer and compresses them
  into `queue_step(interval, count, add)` commands; the microcontroller executes them from a
  timer interrupt, one wake-up per pulse, with deep buffering on the host side
  @klipper-protocol @klipper-stepcompress.
- *Peripheral engines behind a buffer.* FluidNC on the ESP32 generates pulses with the RMT
  peripheral on native pins, or through the I2S peripheral onto external shift registers. Its
  motion is fed through a buffer of step segments, and its configuration documents the price:
  feed-hold and override latency of roughly 10 ms per buffered segment @fluidnc-stepping. Any
  buffered design has to bound that latency.
- *Dedicated logic.* LinuxCNC with Mesa boards generates pulses in an FPGA. Each pulse
  generator follows a position or velocity command, and the host updates its rate on every
  servo cycle @linuxcnc-hostmot2.
- *Timer reloaded by DMA.* ST's cookbook describes the DMA burst technique used here to update a
  timer's period and compare registers together @an4776, and Simplexity describes DMA-driven
  PWM for stepper control along the same lines @simplexity.

`pulse_generator` belongs to the last group. Like the DMA-based engines, it costs no interrupt
per pulse. Unlike a fixed time-slot design, every entry is a whole timer period of arbitrary
length, so timing resolution is one tick at any rate. And the latency of the buffer is bounded by
construction (@sec:window), which makes the scheduled mode usable from a control loop.
