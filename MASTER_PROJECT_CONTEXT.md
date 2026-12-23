# Z80 Retro Computer — Master Project Context

This document is the consolidated project context and technical reference for future development and troubleshooting. **All repository documentation must be written in English**, even when discussions with the assistant are in Spanish.

## Current validated baseline (2026-12-23)

- General-purpose monitor 1.01.01, ROM CRC 3937h. Source and generated EEPROM image are under `firmware/monitor/`. The monitor is complete for the agreed validation suite and serves as the loader for independent programs.
- Native CP/M 2.2 runs on the actual 8 MHz board with the original CCP and BDOS, custom BIOS, UART console, 16 KiB RAM disk and its own LCD version banner. The released image contains an empty RAM disk.
- The operator confirmed the schematics reflect the working hardware modifications. The PCB layout and fabrication files require synchronization before the next fabrication.
- Next development objectives: persistent storage for CP/M and the new PCB revision. The compact monitor redesign is closed.

## Assistant guidelines
- Provide concrete, direct, technically precise instructions.
- Prioritize the fabricated PCB; avoid unnecessary redesign.
- Clearly label facts as **CONFIRMED**, ideas as **PROPOSED**, and unresolved items as **PENDING**.
- Do not invent pins, nets, polarity, or source details. Inspect the actual schematic and ASM when needed.
- The user has no oscilloscope or logic analyzer; use multimeter, continuity, LEDs, and switches.
- Separate signal name, physical pin, polarity, and activation condition.
- Prefer equations and truth tables. Do not repeat disproved diagnoses.

## Project and PCB
- Z80-compatible retro computer on a fabricated and populated 2-layer PCB, designed in KiCad 10.
- Freerouting 2.2.4 fixed an SES parsing issue in 2.2.3.
- DRC before the original fabrication: zero violations and zero unconnected items.
- **CONFIRMED (2026-12-23):** The operator confirms all current KiCad schematics reflect the hardware modifications already made to the working board. These schematics are the authoritative design reference. The PCB layout, exported BOM and fabrication outputs still belong to the earlier revision.
- **PENDING:** Synchronize the PCB layout with the current schematics, incorporate the track and logic-gate changes, run ERC/DRC, regenerate the BOM and fabrication outputs, then order and validate the new board revision.
- Focus on testing, bring-up, and firmware rather than redesign.

## CPU and reset
CPU: Z80-compatible DIP-40 processor purchased from AliExpress and advertised as an original 8 MHz part. Earlier project notes identified an SGS/ST Z8400AB1 Z80A. The installed processor’s authenticity and exact manufacturer/speed grade remain unverified.
- **CONFIRMED (2026-12-23):** The operator installed an 8 MHz crystal for the CPU clock. Monitor and CP/M hardware tests passed with this configuration. Use 8 MHz for firmware timing.
- The current schematic identifies the CPU crystal as 8 MHz. The PCB footprint value and exported BOM still identify the historical 4 MHz crystal.
- RESET pin 26, active-low; BUSREQ pin 25, WAIT pin 24, BUSACK pin 23, WR pin 22, RD pin 21, IORQ pin 20, MREQ pin 19, HALT pin 18, INT pin 16, NMI pin 17, CLK pin 6, +5 V pin 11, GND pin 29.
- A0–A10: pins 30–40; A11 pin 1, A12 pin 2, A13 pin 3, A14 pin 4, A15 pin 5. RESET is pin 26; pin 35 is A5.
- BUSREQ, WAIT, INT and NMI are normally held inactive HIGH with 10k pull-ups.
- NOP (00h) takes 4 T-states. HALT opcode is 76h. Z80 refresh behavior can cause misleading address LED patterns around 80h.
- Reset circuit uses RC, pushbutton and two 74HC14 inverters. RESET is LOW normally and HIGH while reset is asserted; RESET_INV is HIGH normally and LOW during reset.
- Z80 RESET pin 26 and 74HC273 active-low MR receive RESET_INV. WD8250 active-high MR pin 35 and 82C55 active-high reset receive RESET.
- Z80 reset must be asserted for at least three complete clock cycles.

## Confirmed bring-up milestone (2026-09-10)
Reset, ROM fetch, execution, HALT, ROM/RAM selection, ROM reads and 74HC138 outputs were tested. Apparent random address/data LED patterns during slow/manual clocking were misleading. Do not redesign the bus or decoder based on those observations.

## Memory architecture
- ROM: 28C256, 32 KiB.
- SRAM: 24512AK, 64 KiB × 8; SRAM A0–A15 were originally connected directly to Z80 address lines.
- **Standard mode:** ROM at 0000h–7FFFh; SRAM at 8000h–FFFFh.
- **RAMONLY mode:** SRAM at 0000h–FFFFh.
- 7FFFh is ROM in standard mode. Set SP to valid RAM (e.g. FFFFh) before CALL/RET.
- The previous monitor software reserved F000h–FFFFh for buffer, variables and stack; this was a firmware convention, not hardware protection.
- **CONFIRMED boot transition and basic commands (2026-11-15):** `monitor.asm` implements a RAM-resident monitor map at 0000h–0FFFh, with user RAM at 1000h–FFFFh. The copied image uses code/text below 0800h, a command buffer at 0800h–087Fh, variables through 0888h, and a private stack from 0FFFh downward. The board reported `ROM OK CRC:E711`, `RAM OK`, `RAM-only OK`, and the `Z80>` prompt. Basic `help`, `dump`, `load`, `loadbin`, and `go` paths are confirmed; the command validation suite passed on 2026-12-23.
- **CONFIRMED resident ranges:** source ROM ranges 012Fh–047Ch, 04CBh–04FBh, and 0596h–07ABh are copied in version 1.01.01 to their 8000h aliases before the mode switch. After the switch they appear at the same low SRAM addresses. The gaps, including 0000h–012Eh, are intentionally not copied because they are ROM-only startup code; do not treat their zero contents as a fault.

## Memory decoder — confirmed
Inputs: A15, effective ROMENABLE, MREQ. ROM_CS and RAM_CS are active-low.

Logic:
```
ROM_CS = NOT[(ROMENABLE AND NOT A15) AND NOT MREQ]
RAM_CS = NOT[(A15 OR NOT ROMENABLE) AND NOT MREQ]
```
Equivalent named signals:
- nA15 = NOT A15
- nROMENABLE = NOT ROMENABLE
- nMREQ = NOT MREQ
- ROM_CS = NOT[(ROMENABLE AND nA15) AND nMREQ]
- RAM_CS = NOT[(A15 OR nROMENABLE) AND nMREQ]

Recorded connections:
- 74HC04: A15 pin 1 → pin 2 (nA15); ROMENABLE pin 5 → pin 6 (nROMENABLE); MREQ pin 11 → pin 10 (nMREQ). Pin 3 receives 74HC08 pin 6; pin 4 is ROM_CS. Pins 8/9 are associated with the 74HC08 pin 8 RAM path as recorded in the schematic notes.
- 74HC08: pin 1 ROMENABLE; pin 2 nA15; pin 3 = ROMENABLE AND nA15; pin 4 receives pin 3; pin 5 nMREQ; pin 6 ROM path AND result; pin 9 receives 74HC32 pin 3; pin 10 nMREQ; pin 8 RAM path AND result.
- 74HC32: pin 1 A15; pin 2 nROMENABLE; pin 3 = A15 OR nROMENABLE.

For MREQ=0:
| ROMENABLE | A15 | ROM | RAM |
|---|---|---|---|
| 0 | 0 | OFF | ON |
| 0 | 1 | OFF | ON |
| 1 | 0 | ON | OFF |
| 1 | 1 | OFF | ON |

The decoder is considered correct for the intended architecture. Do not conflate the SRAM address A15 modification proposal with RAM_CS selection logic.

## ROM control latch
- 74HC273 MR is active-low.
- Q0/pin 2 is associated with ROM control. Reset clears latch outputs; inversion before the decoder means effective ROMENABLE is HIGH after reset.
- Keep physical Q0 distinct from effective ROMENABLE.
- Q1/pin 5 drives LCD_RS.
- Control port 10h is a write-only latch. Its Q0/Q1 combinations are 00h (ROM enabled, LCD command), 02h (ROM enabled, LCD data), 01h (RAM_ONLY, LCD command) and 03h (RAM_ONLY, LCD data). All write operations to the latch must deliberately preserve the intended memory mode. CP/M uses 01h and 03h for its LCD updates; writing 00h or 02h while executing low SRAM could re-enable ROM.

## I/O map
| Address range | Device | Decoder |
|---|---|---|
| 00h–07h | WD8250 UART | Y0 |
| 08h–0Fh | 82C55 PPI | Y1 |
| 10h–17h | 74HC273 CONTROL latch | Y2 |
| 18h–1Fh | HD44780 LCD | Y3 |
| 20h–27h | LEDs | Y4 |
| 28h–2Fh | Switches / 74HC244 | Y5 |
| 30h–37h | Expansion A | Y6 |
| 38h–3Fh | Expansion B | Y7 |

74HC138 has two active-low enables and one active-high enable. IORQ is active-low. Verify actual pin polarity before changing wiring.

## WD8250 UART
- UART I/O range 00h–07h, Y0.
- Clock: 1.8432 MHz; 115200 baud, 8N1, divisor 1.
- LSR offset 5; DR bit 0; THRE bit 5.
- BAUDOUT pin 15 → RCLK pin 9.
- MR pin 35 is active-high and receives RESET.
- D0–D7 connect to data bus; A0–A2 to Z80 A0–A2.
- /DISTR pin 21 is associated with /RD; /DOSTR pin 18 with /WR; ADS must be appropriate when address/select are stable.
- RX/TX tested.
- Terminal command: `screen /dev/ttyUSB0 115200`; exit with Ctrl+A, K, Y.
- The RAM-resident monitor and CP/M reuse the initialized UART. Close the serial terminal before using sendbin.py, then reopen it to issue go.

## LCD
- HD44780-compatible LCD is independent of the 82C55.
- D0–D7 connect to Z80 data bus.
- RS connects directly to 74HC273 Q1/pin 5 (no inversion).
- E is driven from 74HC138 Y3 through an inverter (active-low decoder output to active-high LCD E).
- R/W is tied to GND (write-only).
- I/O range 18h–1Fh; RS=0 selects commands, RS=1 data.
- ROM startup initializes the LCD. CP/M replaces only the second line with CP/M 2.2 on its own cold and warm starts. The CP/M banner is confirmed on the physical LCD.
- See `architecture/lcd.md` for the historical LCD initialization/test program.

## Switches and LEDs
- Switches use 74HC244 at 28h–2Fh/Y5.
- `/OE = SWITCH_CS OR RD` through a 74HC32. Since both inputs are active-low, 74HC244 is enabled only when SWITCH_CS=0 and RD=0.
- RD was previously left floating and then corrected.
- Validated test:
```asm
        IN A,(28h)
        OUT (20h),A
        HALT
```
- LEDs are on port 20h–27h through a 74HC273. Both switch and LED paths have been validated.

## 82C55 PPI
- I/O range 08h–0Fh/Y1.
- Reset is active-high.
- **CONFIRMED (2026-12-06):** The static Mode 0 test lit all 24 outputs after writing FFh to ports A, B and C. Pressing reset extinguished all LEDs, and they lit again after startup.
- **CONFIRMED (2026-12-06):** The standalone Mode 0 input monitor reads A, B and C and refreshes the LCD with their hexadecimal values. The bidirectional output sweep also passed.
- ROM startup writes 9Bh to 0Bh to leave A, B and both halves of C as inputs with their output drivers disabled. The input bus holders remain active. The integrated ROM boot is CONFIRMED (2026-12-23), version 1.01.00, CRC 0982h.

## EEPROM programming history
- T48/Minipro successfully wrote, read and verified the AT28C256.
- Historical manual programming used 4.7k pull-downs, switches to VCC and manual /WE pulses; setting a bit to 1 previously resulted in FF.
- Revisit only if the issue recurs. Check CE/OE/WE, address/data stability, polarity, actual levels and pull-downs; do not assume delay is the cause.

## KiCad and PCB notes
- KiCad 10.0.4 on macOS.
- Freerouting 2.2.4 fixed SES parsing issues seen in 2.2.3.
- Ground zone: draw filled zone on copper layer, assign GND, refill with B.
- F.Mask/B.Mask are solder-mask openings, not copper; include them in Gerber output.
- If GND seems disconnected, inspect layer, clearance, thermal connection, net and refill status.
- Do not invent menu names for duplicate-track removal.

## Monitor text and versioning
Current ASM definitions:
- TITLE_TEXT: `-Z80  mainboard-`
- MONITOR_PREFIX: `Monitor  `
- START_TEXT contains CR/LF and `Z80 mainboard - AlberTovar@gmail.com - 2026`
- VERSION_TEXT: `1.01.01`
- Define the version string only once and reuse it. Increment only for a complete monitor program.

## ROM startup / RAM-resident monitor split (confirmed boot transition, 2026-11-15)
ROM startup:
1. Configure the PPI as Mode 0 inputs, then initialize the LCD and display identification/version.
2. Run the LED sweep, display the switch state on the LEDs, and initialize WD8250 for 115200, 8N1.
3. Calculate CRC.
4. Report CRC result over serial.
5. Test the lower physical SRAM and copy the selected resident code, UART/hex output routines and monitor text to SRAM only if CRC passes.
6. Perform the in-place ROM-to-RAM transition: the instruction after the control-latch OUT is fetched from copied low SRAM.
7. On CRC failure, remain in a safe ROM-side error state.

Fixed-address copying is intentional. The ROM sources are copied to `source + 8000h` while Q0 is low, so they reappear at their original low addresses after RAM-only mode is enabled. `RAM_MODE_ENTRY` executes at 0154h after the latch write. The copy includes `CRLF_TEXT` at 0596h because `dump` requires it for line endings.

RAM-resident monitor:
- Command interpreter and handlers (help/load/loadbin/dump/go as confirmed in the actual ASM).
- UART routines using the already initialized WD8250.
- Variables, command buffer and private stack in 0000h–0FFFh.
- Protect 0000h–0FFFh from user writes and permit user area 1000h–FFFFh according to command range semantics.
- Exclude ROM-only PPI and LCD startup, the banner, CRC calculation/reporting and UART initialization.
- `monitor.asm` implements this split. The transition, post-transition RAM test, and basic `help`, `dump`, `load`, `loadbin`, and `go` paths are confirmed; the command validation suite passed on 2026-12-23.

## CRC
CRC-16/CCITT-FALSE:
- Initial value FFFFh.
- Polynomial 1021h.
- MSB-first.
- Calculated over 0000h–7FFDh.
- Stored at 7FFEh–7FFFh, MSB first.
- ROM image is padded/fill-sized to 32768 bytes.

## SRAM A15 and ROM/RAM transition — confirmed boot transition (2026-11-15)
- The current `Memory.kicad_sch` routes Z80 A15 and the physical Q0 ROM-control latch output (`ROM_ENABLE` net) through U9 (74HC08) to SRAM A15. The schematic therefore indicates `A15_SRAM = A15_Z80 AND Q0`.
- Q0 is reset low. During ROM startup/copy it forces physical SRAM A15 low, so writes at logical 8000h+ fill physical SRAM 0000h–7FFFh. Writing 01h to the control latch sets Q0 high; ROM is disabled by the decoder inversion and SRAM A15 then follows Z80 A15.
- SRAM chip select continues to use original Z80 A15 through the existing decoder.
- The firmware copies the successor of its control-latch OUT at the same low address in SRAM, then sets SP to 0FFFh without executing RET across the mapping change.
- The observed successful transition and RAM-only test confirm this path sufficiently for the current boot implementation. Basic `help`, `dump`, `load`, `loadbin`, and `go` paths are confirmed; the command validation suite passed on 2026-12-23.


**CONFIRMED command validation suite (2026-12-23):** The lower boundary is confirmed: `load 0fff` and `loadbin 0fff 0001` reject. The upper endpoints are confirmed: `load ffff`, `sendbin.py` with `loadbin FFFF 0001`, and `loadbin FFFE 0002` all store bytes correctly. Crossing rejection is confirmed by `loadbin FFFF 0002` and `loadbin FFFE 0003`; `dump ffff 0000` correctly reports a syntax error. A 16 KiB binary transfer to 2000h–5FFFh completed on 2026-12-23, with all 16,384 bytes verified against the original file. The `go 1000` return path via C9h (RET) is CONFIRMED (2026-12-23). On 2026-12-23, interactive `load FFFF` with `A5 5A` rejected the second byte with `load range error` and retained A5h at FFFFh. Zero-length rejection is CONFIRMED (2026-12-23): `loadbin 1000 0000` returned `load range error` without `READY`.

## Native CP/M — validated system
**CONFIRMED — CP/M as a separate RAM-loaded operating system (2026-12-23).** The validated general-purpose monitor 1.01.01 is the system loader. CP/M will be loaded through UART and started with the existing go command. CP/M owns the low RAM once started, and hardware reset restores the monitor. Develop CP/M in `firmware/cpm/`. The initial page-zero and transient entry test passed on 2026-12-23. The native CP/M 2.2 build with a custom WD8250 BIOS and 16 KiB RAM disk passed emulator tests. Native cold boot and the empty RAM disk directory are CONFIRMED on the physical board (2026-12-23). File creation, warm boot and deletion are also CONFIRMED on the board. The 60 KiB image with a preloaded HELLO.COM passed board validation. DIR listed the file, HELLO printed its expected message and returned to A>. Native CP/M 2.2 with the RAM disk is CONFIRMED. The CP/M BIOS also displays CP/M 2.2 on the second LCD line while preserving RAM_ONLY mode, confirmed on the board. Load `firmware/cpm/cpm22.bin` at 1000h and start with `go 1000`.
### CP/M memory and integration contract

| Address range | Purpose |
|---|---|
| 0000h–00FFh | Page zero, including warm boot vector at 0000h, BDOS jump at 0005h, default DMA at 0080h |
| 0100h–83FFh | Transient program area before CCP |
| 8400h–8BFFh | CCP |
| 8C00h–99FFh | BDOS (entry at 8C06h) |
| 9A00h–9FFFh | Custom BIOS (cold/warm entries at 9A00h/9A03h) |
| A000h–B5FFh | Pristine CCP/BDOS copy for warm boots |
| B600h–BFFFh | BIOS stack and free space |
| C000h–FFFFh | 16 KiB volatile disk A: |

- Build with `firmware/cpm/build_cpm.py`, ASL/P2BIN for the upstream 8080 CCP/BDOS and z80asm for the loader/BIOS. The original source and license are preserved in `firmware/cpm/upstream/`.
- Load the raw 61,440-byte `firmware/cpm/cpm22.bin` at 1000h using sendbin.py, then execute go 1000. CP/M owns the low RAM once started. The monitor's command protections are a software policy and loaded programs can write low memory.
- Disk geometry: 128-byte records, 32 sectors/track, four tracks, 1 KiB blocks, 32 directory slots, one directory block, 15 KiB usable space. The build option `--file` embeds host files into the initial disk. Published image starts empty. Cold boot preserves the supplied disk image, and Ctrl+C warm boot restores the CCP/BDOS while retaining disk contents. Hardware reset restores the monitor and clears the volatile disk.
- Changing CP/M must not require a monitor rebuild or EEPROM programming. The monitor is a general-purpose loader for CP/M and any other native program.
- No persistent disk controller or disk protocol is validated. Select storage and implement it in the CP/M BIOS as the next development task.

## TODO / pending work
1. **Persistent storage:** select and implement a storage backend after the initial native CP/M bring-up.
2. **PCB revision:** update the layout from the fully synchronized schematics, verify routing and design rules, regenerate fabrication files, order and validate the new board.

The proposed compact resident-image redesign is closed by the project owner's decision on 2026-12-23. Keep the existing general-purpose monitor as the validated baseline.

## Current monitor release
- **CONFIRMED (2026-12-23):** Version 1.01.01 (CRC 3937h) restricts `go` to 1000h–FFFFh. Targets below 1000h return `go range error`. The final copied range extends to 07ABh to include the new handler. Existing resident addresses and the 0154h continuation are preserved. Boot and go boundary tests passed. Version 1.01.01 is the current validated baseline, following the full command suite on version 1.01.00 (CRC 0982h).

## Firmware utility scripts
- Utilities live in `firmware/utils/`: `make_rom.py` and `sendbin.py`.
- `make_rom.py` takes the assembled binary (e.g. `monitor.bin`), pads it with `00h` through 7FFDh, computes CRC-16/CCITT-FALSE over 0000h–7FFDh, stores the CRC MSB-first at 7FFEh–7FFFh, and writes a 32 KiB output image (e.g. `monitor_CRC.bin`). The monitor uses this CRC to check ROM integrity. **Program the generated `*_CRC.bin` image into the ROM**, not the original assembler output. Example: `python3 make_rom.py monitor.bin monitor_CRC.bin`.
- `sendbin.py` transfers a binary to the monitor over UART (115200 baud) using the monitor's `loadbin` command and waits for READY and `loadbin complete`.
- Example for the RAM-resident monitor: `python3 firmware/utils/sendbin.py /dev/ttyUSB0 1000 SWITCHES_monitor.bin`. The address argument is parsed as hexadecimal.
- After the confirmed RAM-only transition, `sendbin.py` permits 1000h–FFFFh and prevents a transfer from crossing FFFFh, preserving the resident monitor area. The basic `loadbin` receive protocol is confirmed; boundary and transfer tests passed on 2026-12-23.
- Requires Python 3 and `pyserial`. The unrelated Python package named `serial` conflicts with PySerial. If `serial.Serial` is missing, remove the unrelated package and force-reinstall PySerial 3.5 in the active environment.
- User prefers incremental physical board tests with exact terminal commands and expected output. Record only the observed results as CONFIRMED. Keep test programs and test binaries local when publishing the project, as requested by the operator.
