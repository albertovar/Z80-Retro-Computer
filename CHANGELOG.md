# Project history

## 2026-12-23

- CONFIRMED monitor 1.01.01, ROM CRC 3937h. The preceding 1.01.00 (CRC 0982h) passed the full command validation suite, including a verified 16 KiB transfer. The 1.01.01 changes add a go execution-range check at 1000h–FFFFh and passed board tests.
- CONFIRMED native CP/M 2.2 as an independent program loaded at 1000h. Cold boot, UART console, RAM disk, file creation and deletion, warm boot, COM execution and LCD version display passed on the physical board. The published image contains an empty RAM disk.
- CONFIRMED current 8 MHz CPU crystal. The installed Z80-compatible CPU was advertised as an original 8 MHz part on AliExpress. Authenticity and exact speed grade are unverified.
- CONFIRMED current KiCad schematics reflect the board modifications. PCB layout synchronization, ERC/DRC, manufacturing files and next board fabrication are pending.
- Closed the compact monitor redesign in favor of a validated general-purpose loader.

## 2026-12-06

- CONFIRMED all 24 PPI output lines using static and bidirectional walking LED tests, and Mode 0 inputs using live LCD readings.
- Integrated PPI startup configuration as inputs in the monitor.

## 2026-11-15

- CONFIRMED ROM-to-RAM transition, lower and upper SRAM tests, and basic monitor commands.

## 2026-09-10

- CONFIRMED initial reset, instruction execution, ROM/RAM selection, and I/O decoder operation.
