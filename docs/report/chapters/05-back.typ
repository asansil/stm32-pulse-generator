#import "../template.typ": *

#heading(level: 1, numbering: none)[References]
#bibliography("../refs.bib", title: none, style: "ieee")

#heading(level: 1, numbering: none)[List of figures]
#outline(title: none, target: figure.where(kind: image))

#heading(level: 1, numbering: none)[List of tables]
#outline(title: none, target: figure.where(kind: table))

#heading(level: 1, numbering: none)[Abbreviations and acronyms] <sec:abbreviations>

#table(
  columns: (auto, 1fr),
  ..th[Term][Meaning],
  [AF], [Alternate function: GPIO mode in which a peripheral drives the pin],
  [APB], [Advanced peripheral bus; APB1 and APB2 clock the timers],
  [ARR], [Auto-reload register: the counter's period minus one],
  [CCM], [Core-coupled memory, a RAM block of the F407 that the DMA cannot reach],
  [CCR], [Capture/compare register of a timer channel],
  [CCxE], [Capture/compare output enable bit of channel _x_],
  [CEN], [Counter enable bit],
  [CI], [Continuous integration],
  [CNT], [Timer counter register],
  [DBM], [Double-buffer mode of an STM32 DMA stream],
  [DCR, DMAR], [Timer DMA control register and DMA address for full transfer (burst interface)],
  [DMA], [Direct memory access],
  [DWT], [Data watchpoint and trace unit; its cycle counter times code on the Cortex-M4],
  [HAL], [Hardware abstraction layer],
  [HT, TC], [Half-transfer and transfer-complete interrupts of a DMA stream],
  [ISR], [Interrupt service routine],
  [NDTR], [Number of data items to transfer: a DMA stream's remaining count],
  [OCxM, OCxPE], [Output compare mode field and compare preload enable bit of channel _x_],
  [OCxREF], [Output compare reference signal of channel _x_],
  [ppm], [Parts per million],
  [PSC], [Prescaler register of a timer],
  [PWM], [Pulse-width modulation],
  [RCR], [Repetition counter register (reserved on TIM2 to TIM5)],
  [SPSC], [Single producer, single consumer],
  [SRAM], [Static RAM],
  [UEV], [Update event of a timer],
  [UG, URS], [Update generation bit and update request source bit of a timer],
)
