# Boot Sequence / ROM→RAM Implementation

## Confirmed
Reset, ROM fetch, execution and HALT; ROM/RAM selection; LCD, UART, switches and LEDs have been tested.

## Startup labels
TITLE_TEXT: “-Z80  mainboard-”
MONITOR_PREFIX: “Monitor  ”
START_TEXT: CR/LF + “Z80 mainboard - AlberTovar@gmail.com - 2026” + CR/LF
VERSION_TEXT: “1.01.01” (single definition reused).

## Confirmed RAM-only boot transition (2026-11-15)

`firmware/monitor/monitor.asm` implements the following sequence. The board produced `ROM OK CRC`, `RAM OK`, `RAM-only OK`, and the `Z80>` prompt on 2026-11-15.

1. ROM stage: LCD/banner → LED/switch checks → UART initialization → CRC report.
2. If ROM CRC fails, the firmware remains in a ROM-side HALT state.
3. The ROM-side RAM test verifies the SRAM lower physical 32 KiB through the 8000h–FFFFh alias.
4. The firmware copies only the resident monitor code, UART/hex output routines, and monitor text to their 8000h aliases.
5. It writes 01h to the control latch. Q0 disables ROM and enables normal SRAM A15 addressing.
6. The next instruction is fetched from its copied low-SRAM counterpart, initializes SP to 0FFFh, and tests 1000h–FFFFh.
7. On success, the monitor accepts user programs in 1000h–FFFFh.

LCD initialization, the banner, UART initialization, CRC code/reporting, and LCD delays remain ROM-only. The basic `help`, `dump`, `load`, `loadbin`, and `go` command paths in RAM-only mode are confirmed; the command validation suite passed on 2026-12-23.

## PPI initialization in the current ROM

Before initializing the LCD, startup writes 9Bh to PPI control port 0Bh. This selects Mode 0 inputs for A, B and both halves of C, disabling the output drivers while the input bus holders remain active. Initialization runs in ROM. The fixed-address resident ranges and transition address are preserved. The standalone PPI tests passed on hardware. The integrated ROM boot is CONFIRMED (2026-12-23), version 1.01.00, CRC 0982h, both RAM tests and the prompt.

## Version 1.01.01 — CONFIRMED (2026-12-23)

The `go` range check extends the last resident copy to 07ABh. Its start at 0596h and the transition at 0154h retain their addresses. Boot with CRC 3937h and the go boundary tests passed on the board.

## Transition constraints
- ROM reads low logical addresses.
- SRAM chip select in standard mode is for logical upper half.
- The U9 gate wiring implements `A15_SRAM = A15_Z80 AND Q0`, where Q0 is the physical ROM-control latch output. The successful transition confirms the expected board behavior.
- The copied continuation must remain at the same low address as the ROM-side OUT successor; the firmware uses this in-place trampoline.
- The command validation suite passed on 2026-12-23.
