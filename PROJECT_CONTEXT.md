# Z80 Retro Computer — Master Project Context

## Assistant guidelines
- Concrete, direct, technically precise.
- Prioritize fabricated PCB; avoid unnecessary redesign.
- Mark facts CONFIRMED, ideas PROPOSED, unresolved PENDING.
- Do not invent pins/nets/polarity or assume source details. Inspect KiCad/ASM.
- User has no scope/logic analyzer; use multimeter, continuity, LEDs, switches.
- Separate signal name, physical pin, polarity, activation condition.
- Prefer equations and truth tables; don't repeat disproved diagnoses.

## PCB / project
Z80-compatible computer; 2-layer KiCad 10 PCB fabricated/populated. Freerouting 2.2.4 fixed SES issue from 2.2.3. DRC before the original fabrication: zero violations/unconnected. The operator confirms the current KiCad schematics are fully updated (2026-12-23). The existing PCB layout and manufacturing outputs are from the earlier revision. Synchronizing the PCB, verifying it and fabricating the next revision are pending.

## CPU
Z80-compatible DIP-40 processor purchased from AliExpress and sold as an original 8 MHz part. The earlier SGS/ST Z8400AB1 identification is historical. Authenticity and exact manufacturer/speed grade remain unverified. The installed 8 MHz CPU crystal and successful operation at that frequency were confirmed by the operator on 2026-12-23. The schematic specifies 8 MHz, while the PCB/BOM retain the historical 4 MHz value.
- RESET pin26 active-low; BUSREQ25 active-low; WAIT24 active-low; BUSACK23; WR22; RD21; IORQ20; MREQ19; HALT18 active-low; INT16 active-low; NMI17 edge; CLK6; +5 pin11; GND29.
- A0–A10 pins30–40; A11 pin1, A12 pin2, A13 pin3, A14 pin4, A15 pin5. RESET is pin26; pin35 is A5.
- BUSREQ/WAIT/INT/NMI held inactive HIGH with 10k pullups.
- NOP 00h takes 4 T-states; HALT 76h. Z80 refresh can cause apparent odd address LED patterns around 80h.
- Reset circuit RC/button/2×74HC14: RESET low normally, high during button; RESET_INV high normal, low during reset. Z80 RESET26 and 74HC273 MR active-low get RESET_INV. WD8250 MR35 and 82C55 reset active-high get RESET. Reset ≥3 full clock cycles.

## Bring-up milestone (2026-09-10)
Reset, ROM fetch, execution, HALT, ROM/RAM select, ROM reads confirmed. 74HC138 outputs tested. Slow/manual LED bus patterns were misleading; don't redesign bus based on them.

## Memory
- 28C256 ROM 32KiB; 24512AK SRAM 64KiB×8. SRAM A0–A15 originally direct to Z80.
- Standard mode: ROM 0000h–7FFFh; SRAM 8000h–FFFFh.
- RAMONLY: SRAM 0000h–FFFFh.
- 7FFFh is ROM in standard mode; set SP in RAM (e.g. FFFFh) before CALL/RET.
- The old monitor used F000h–FFFFh for buffer/vars/stack, a software reservation only.
- **CONFIRMED boot transition and basic commands (2026-11-15):** `monitor.asm` implements a RAMONLY map with the monitor, variables, command buffer and private stack in 0000h–0FFFh, and user RAM in 1000h–FFFFh. The copied resident image ends below 0800h; the command buffer begins at 0800h and the stack begins at 0FFFh. The board reached `RAM-only OK` and `Z80>`; `help`, `dump`, `load`, `loadbin`, and `go` are confirmed in their basic paths, and the command validation suite passed on 2026-12-23.
- **CONFIRMED fixed-address resident copy:** 012Fh–047Ch (monitor code), 04CBh–04FBh (UART/hex routines), and 0596h–07ABh (resident text and go range handler in version 1.01.01) are copied through their 8000h aliases. These ranges retain their low addresses after the switch. The zero-filled 0000h–012Eh interval is intentional ROM-only startup space.

## Memory decoder (confirmed)
Inputs A15, effective ROMENABLE, MREQ. ROM_CS/RAM_CS active-low.
74HC04: A15 pin1→pin2 nA15; ROMENABLE pin5→pin6 nROMENABLE; MREQ pin11→pin10 nMREQ. Pin3 ← 74HC08 pin6; pin4 ROM_CS; pin8/pin9 recorded from 74HC08 pin8.
74HC08: pin1 ROMENABLE; pin2 nA15; pin3 ROMENABLE AND nA15; pin4 ← pin3; pin5 nMREQ; pin6 ROM path AND; pin9 ← 74HC32 pin3; pin10 nMREQ; pin8 RAM path AND.
74HC32: pin1 A15; pin2 nROMENABLE; pin3=A15 OR nROMENABLE.
Equations:
ROM_CS = NOT[(ROMENABLE AND nA15) AND nMREQ]
RAM_CS = NOT[(A15 OR nROMENABLE) AND nMREQ]
MREQ=0: ROMENABLE/A15: 0/0→ROMoff RAMon; 0/1→ROMoff RAMon; 1/0→ROMon RAMoff; 1/1→ROMoff RAMon.
Decoder considered correct. Don't conflate SRAM A15 address with RAM_CS decoder.

## ROM latch
74HC273 MR active-low; Q0/pin2 associated with ROM control. Reset clears Q outputs; inverter makes effective ROMENABLE high after reset. Q0 physical vs ROMENABLE effective must be distinguished. LCD_RS Q1/pin5. Control port 10h values are 00h/02h in ROM mode and 01h/03h in RAM_ONLY mode for LCD command/data respectively. CP/M must preserve Q0 high.

## I/O
00–07 UART Y0; 08–0F 82C55 Y1; 10–17 control latch Y2; 18–1F LCD Y3; 20–27 LEDs Y4; 28–2F switches Y5; 30–37 expansion A Y6; 38–3F expansion B Y7. 74HC138 two active-low enables, one active-high; IORQ active-low.

## UART WD8250
Clock 1.8432MHz; 115200 8N1, divisor 1; LSR offset5, DR bit0, THRE bit5. BAUDOUT pin15→RCLK pin9. MR pin35 active-high→RESET. D0–D7 bus; A0–A2 Z80 A0–A2. /DISTR21 related to /RD; /DOSTR18 related to /WR; ADS25 stable. UART RX/TX validated. The RAM-resident monitor reuses this configuration without reinitializing the UART.

## LCD
Independent of 82C55. D0–D7 Z80 bus; RS directly Q1 pin5; E from Y3 through inverter; R/W GND; range 18h–1Fh; RS0 commands/RS1 data. ROM startup initializes the LCD. CP/M updates line 2 to CP/M 2.2 through its own BIOS, confirmed on hardware. Historical init/test is in architecture/lcd.md.

## Switches/LEDs
Switches via 74HC244 at 28h–2Fh/Y5. /OE = SWITCH_CS OR RD via 74HC32; enabled when both active-low signals are low. RD was once floating and corrected. Validated test: IN A,(28h); OUT (20h),A; HALT. LEDs port20h–27h via 74HC273. Both validated.

## PPI
82C55 range 08h–0Fh; reset active-high. **CONFIRMED (2026-12-06):** The static Mode 0 test lit all 24 LEDs with FFh on ports A, B and C. The LEDs went out during reset and lit again after startup. The bidirectional single-output sweep also passed. The Mode 0 input monitor displayed live A, B and C readings in hexadecimal. The main monitor ROM writes 9Bh to 0Bh at startup to disable the PPI output drivers while keeping the input bus holders active. The integrated ROM boot is CONFIRMED (2026-12-23), version 1.01.00, CRC 0982h.

## EEPROM history
T48/Minipro successfully wrote/read/verified 28C256. Historical manual write with 4.7k pull-downs, switches to VCC and /WE pulse had symptom 1→FF. Only revisit if recurring; check CE/OE/WE, stable address/data, polarity, actual levels and pull-downs, not delay alone.

## KiCad / PCB
KiCad 10.0.4 macOS. Freerouting 2.2.4 fixed SES parsing issue. Ground zone: copper layer/net GND, refill B. F.Mask/B.Mask are solder-mask openings, not copper, include in Gerbers. Check layer, clearance, thermal, net and refill if GND connection appears missing. Avoid inventing duplicate-track menu names.

## Startup text/version
TITLE_TEXT “-Z80  mainboard-”; MONITOR_PREFIX “Monitor  ”; START_TEXT includes CR/LF and “Z80 mainboard - AlberTovar@gmail.com - 2026”; VERSION_TEXT “1.01.01”. Version label is defined once.

## ROM/resident split (confirmed boot transition, 2026-11-15)
ROM stage: PPI inputs; LCD/banner; UART init; CRC; serial CRC report; lower-SRAM test; copy of the selected resident ranges; in-place ROM-disable transition. CRC failure stays in a ROM-side HALT state.
Resident stage: command interpreter and handlers (help/load/loadbin/dump/go); UART and hexadecimal output routines using the existing UART configuration; vars/buffer/private stack at 0000h–0FFFh; user RAM 1000h–FFFFh. PPI initialization, LCD boot text/init, CRC calculation/reporting and UART initialization remain ROM-only. A post-transition test verifies 1000h–FFFFh. The switch continuation executes at 0154h; the monitor is not currently a compact image beginning at 0000h.

## CRC
CRC-16/CCITT-FALSE: init FFFFh, polynomial 1021h, MSB first, over 0000h–7FFDh; stored 7FFEh–7FFFh MSB first. ROM file padded to 32768 bytes.

## SRAM A15 / critical transition (confirmed boot transition, 2026-11-15)
The current Memory schematic shows U9 gating Z80 A15 with the physical Q0 latch output (`ROM_ENABLE`) before SRAM A15. The firmware copies low-ROM resident ranges to their 8000h aliases while Q0 is low, then writes 01h to Q0. The successor of that OUT is copied at the same low address, providing the first RAM-only fetch. SRAM CS still uses original Z80 A15. The successful `RAM-only OK` result and prompt confirm this sequence for the current boot path.

## Command validation
- **CONFIRMED command validation suite:** `load` and `loadbin` reject 0FFFh; `load`, `sendbin.py`/`loadbin FFFF 0001`, and `loadbin FFFE 0002` write correctly at the upper boundary; `loadbin FFFF 0002` and `loadbin FFFE 0003` reject crossings; and `dump ffff 0000` reports a syntax error. A 16 KiB binary transfer to 2000h–5FFFh completed on 2026-12-23, with all 16,384 bytes verified against the original file. The `go 1000` return path via C9h (RET) is CONFIRMED (2026-12-23). On 2026-12-23, interactive `load FFFF` with `A5 5A` rejected the second byte with `load range error` and retained A5h at FFFFh. Zero-length rejection is CONFIRMED (2026-12-23): `loadbin 1000 0000` returned `load range error` without `READY`.

## Validated releases (2026-12-23)
- **CONFIRMED (2026-12-23):** Version 1.01.01 (CRC 3937h) restricts `go` to 1000h–FFFFh. The final copied range extends to 07ABh. Boot and go boundary tests passed. Version 1.01.01 is the current validated baseline.
- **CONFIRMED (2026-12-23):** Native CP/M as an independent RAM-loaded program in `firmware/cpm/`. The current monitor is the general-purpose validated loader. CP/M takes ownership of low RAM after execution starts, and reset restores the monitor. The compact resident-image redesign is closed. The native page-zero test passed on 2026-12-23. CP/M 2.2 with a 16 KiB RAM disk passed emulator tests. Native cold boot and empty directory are confirmed on the physical board (2026-12-23). File creation, warm boot and deletion passed on the board. The seeded 60 KiB image passed board validation: DIR listed HELLO.COM and HELLO printed its expected message and returned to A>. The CP/M BIOS LCD version banner on line 2 is confirmed on the board. Persistent storage remains pending.


## CP/M integration and future work

Load the independent 60 KiB image from `firmware/cpm/cpm22.bin` at 1000h and start with go 1000. CP/M page zero and transient entry use 0000h, 0005h and 0100h. CCP is at 8400h, BDOS at 8C00h, BIOS at 9A00h. Warm boot reloads the system from A000h–B5FFh, BIOS stack starts at BFFFh and the volatile 16 KiB disk occupies C000h–FFFFh. The released image starts with an empty disk. Build-time --file options can include host files. Ctrl+C preserves disk contents, hardware reset restores the monitor and clears RAM.

Keep the general-purpose monitor independently validated. The operator prefers sequential hardware tests with one step and expected output at a time. Tests remain local when publishing. For full details use [master context](MASTER_PROJECT_CONTEXT.md) and [CP/M documentation](firmware/cpm/README.md).

- **PENDING:** persistent storage for CP/M.
- **PENDING:** synchronize the PCB layout from the current schematics, run ERC/DRC, regenerate manufacturing outputs and fabricate/test the new revision.
