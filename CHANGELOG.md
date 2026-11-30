# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2026-11-30

Complete rewrite. The library no longer depends on the STM32 HAL and no
longer takes an interrupt per edge: each output is a timer in PWM mode whose
period and compare registers are fed by a circular DMA stream. Nothing from
the 1.x API is kept; see "Migrating from 1.x" below.

### Added

- HAL-independent core in C99 (`include/pulse_generator.h`,
  `src/pulse_generator.c`): no vendor headers, no heap, no RTOS. Everything
  hardware-specific goes through a `pulse_generator_ops_t` table of six
  hooks (`get_tick_hz`, `get_period_max`, `get_entry_layout`,
  `stream_start`, `stream_stop`, `get_stream_remaining`), with a per-output
  `hw` handle so one const table serves every output.
- DMA engine: one circular buffer of entries (period + compare) per output,
  refilled half by half from the DMA half-transfer and transfer-complete
  interrupts (`pulse_generator_notify_dma_half_complete()`,
  `pulse_generator_notify_dma_complete()`). The latency of every change is
  bounded by a configurable window (`window_us`, `entries`).
- Three generation modes on the same engine:
  - Fixed count: `pulse_generator_start_fixed_count()`, stops by itself.
  - Continuous: `pulse_generator_start_continuous()` and
    `pulse_generator_set_frequency()` while running.
  - Scheduled: arbitrary intervals streamed through a caller-owned queue
    (`pulse_generator_prepare_scheduled()`,
    `pulse_generator_queue_events()`, `pulse_generator_start_scheduled()`,
    `pulse_generator_finish_scheduled()`, `pulse_generator_get_free_space()`,
    `pulse_generator_get_pending_events()`,
    `pulse_generator_get_underrun_count()`).
- Pulse shape: 50 % duty or a fixed high time in ns
  (`pulse_generator_set_pulse_shape()`).
- Event callback with `COMPLETE`, `LOW_WATERMARK` and `UNDERRUN`.
- State and counters: `pulse_generator_get_state()`,
  `pulse_generator_is_busy()`, `pulse_generator_get_pulse_count()`,
  `pulse_generator_reset_pulse_count()`.
- Optional utilities in `include/pulse_generator_util.h`: unit conversions
  (`pulse_generator_us_to_ticks()`, `pulse_generator_ns_to_ticks()`,
  `pulse_generator_ticks_to_us()`, `pulse_generator_hz_to_ticks()`), a
  drift-free iterator that spreads n pulses over T ticks
  (`pulse_generator_spread_t`) and an absolute-time timeline
  (`pulse_generator_timeline_t`).
- CMake build (static library `pulse_generator`, `dev` preset) and 175 host
  unit tests with Unity against a mock platform
  (`PULSE_GENERATOR_BUILD_TESTS`).
- Three example projects for the STM32F407 Discovery board, built with
  STM32CubeCLT: `stm32f407_discovery_fixed_count`,
  `stm32f407_discovery_continuous` and `stm32f407_discovery_scheduled_dma`,
  each with a reference STM32F4 HAL platform layer.
- GitHub Actions: build and tests on pushes and pull requests; the
  technical report (Typst) is built as a PDF and attached to each release.
- MIT license.

### Changed

- **Breaking:** new public API under the `pulse_generator_` prefix. The
  `PulseGen_*` functions, `PulseGen_HandleTypeDef` and
  `PulseGen_InitTypeDef` are gone.
- **Breaking:** the timer runs in PWM mode with ARR/CCR preload and a DMA
  stream on its update event, instead of Output Compare in toggle mode with
  one interrupt per edge. CubeMX configurations made for 1.x do not work
  as-is.
- **Breaking:** one timer (and one DMA stream) per output. 1.x could share a
  timer between several channels.
- Repository layout: `include/`, `src/`, `tests/`, `examples/`, `docs/`.
  The timing spreadsheet moved to `docs/PulseGen.xlsx`.

### Removed

- STM32 HAL dependency inside the library, including the APB1/APB2 timer
  detection macros.
- `PulseGen_HalfPulseCallback()` and the `HAL_TIM_OC_DelayElapsedCallback`
  wiring it required.
- The 1.x STM32CubeIDE examples (`Examples/PulseGenerator_Single`,
  `Examples/PulseGenerator_Multiple`) and the `Pulse_Generator/` folder.

### Migrating from 1.x

| 1.x | 2.0.0 |
|---|---|
| `PulseGen_Init()` | `pulse_generator_init()` with a config and the platform ops |
| `PulseGen_GeneratePulses(h, n)` | `pulse_generator_start_fixed_count()` |
| `PulseGen_Start()` | `pulse_generator_start_continuous()` |
| `PulseGen_SetPulseFreq()` | `pulse_generator_set_frequency()` (continuous) |
| `PulseGen_Stop()` | `pulse_generator_stop()` |
| `PulseGen_HalfPulseCallback()` in `HAL_TIM_OC_DelayElapsedCallback` | `pulse_generator_notify_dma_half_complete()` / `_complete()` in the DMA stream callbacks |
| `MaxPulseFreq` / `MinDeltaCCR` | `window_us`, `entries` and `min_entry_ns` in the config |

## [1.0.0] - 2025-09-15

First release: HAL-based pulse generator for STM32 using timers in Output
Compare toggle mode, with finite and continuous modes and several
generators per timer.

[2.0.0]: https://github.com/asansil/stm32-pulse-generator/compare/v1.0.0...v2.0.0
[1.0.0]: https://github.com/asansil/stm32-pulse-generator/releases/tag/v1.0.0
