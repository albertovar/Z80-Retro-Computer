# Memory Map

## Standard mode (confirmed)
| Range | Device |
|---|---|
| 0000h–7FFFh | 28C256 ROM |
| 8000h–FFFFh | SRAM (32KiB visible) |

7FFFh is ROM, not RAM. Stack in RAM before CALL/RET (e.g. SP=FFFFh).

## RAMONLY (confirmed)
| Range | Device |
|---|---|
| 0000h–FFFFh | SRAM (64KiB) |

## RAM-resident monitor map (confirmed boot transition, 2026-11-15)
| Range | Purpose |
|---|---|
| 0000h–0FFFh | Monitor, variables, input buffer, private stack (4KiB) |
| 1000h–FFFFh | User RAM (60KiB) |

`monitor.asm` implements this layout. Its copied resident code and text occupy addresses below 0800h; the command buffer is 0800h–087Fh, variables finish at 0888h, and the private stack grows down from 0FFFh. The board completed the ROM-to-RAM transition and the 1000h–FFFFh RAM test on 2026-11-15. Basic `help`, `dump`, `load`, `loadbin`, and `go` command paths are confirmed; the command validation suite passed on 2026-12-23.

## Transition notes
With ROM enabled, RAM_CS selects logical 8000h–FFFFh. The current schematic routes Z80 A15 and the physical Q0 ROM-control latch output through U9 to SRAM A15. The firmware copies selected low-ROM resident ranges to their 8000h aliases, then writes 01h to the control latch. The instruction following that OUT is present at the same low address in copied SRAM, so it is the first instruction fetched after ROM is disabled. This sequence was confirmed by a successful RAM-only boot on 2026-11-15.
