# Z80 Retro Computer

![Z80 Retro Computer — 3D PCB render](docs/images/Z80_mainboard.png)

Z80-compatible homebrew computer.

## Hardware revision status

The operator confirmed on 2026-12-23 that the current KiCad schematics incorporate all modifications tested on the assembled board. The PCB layout and manufacturing files still represent the earlier revision. Updating the layout, checking the design, regenerating fabrication files and manufacturing the next revision remain pending. See [PCB revision status](hardware/pcb/README.md).

## Architecture
- CPU: Z80-compatible DIP-40 processor purchased from AliExpress and sold as an original 8 MHz part. Authenticity and exact speed grade are unverified. The current board uses an installed 8 MHz crystal and has passed the monitor and CP/M tests at that frequency.
- ROM: 28C256, 32 KiB;
- RAM: 24512AK, 64 KiB.
- Standard mode: ROM at 0000h–7FFFh; SRAM at 8000h–FFFFh.
- RAM_ONLY mode: SRAM at 0000h–FFFFh.
  
### Memory map

The Z80 has a 64 KiB address space. The board supports two memory configurations:

#### Standard mode (ROM enabled)

| Z80 address range | Size | Device | Description |
|---|---:|---|---|
| `0000h–7FFFh` | 32 KiB | AT28C256 EEPROM | ROM at the bottom of memory; execution after reset starts here. |
| `8000h–FFFFh` | 32 KiB | SRAM | RAM in the upper half; first RAM address is `8000h`. |

During standard-mode startup, the firmware uses the SRAM `8000h–FFFFh` alias. The RAM-resident monitor does not use this as its user-memory layout.

#### RAM_ONLY mode (ROM disabled)

| Z80 address range | Size | Device | Description |
|---|---:|---|---|
| `0000h–FFFFh` | 64 KiB | SRAM | SRAM occupies the entire address space; ROM is not visible. |

The RAM_ONLY firmware layout reserves `0000h–0FFFh` for the monitor, command buffer, variables and stack, and exposes `1000h–FFFFh` as user RAM. The ROM-to-RAM transition, post-transition RAM test, and the basic `help`, `dump`, `load`, `loadbin`, and `go` command paths are **CONFIRMED** on hardware (2026-11-15). The command validation suite passed on 2026-12-23.

| Feature | Standard mode | RAMONLY mode |
|---|---|---|
| `0000h–7FFFh` | ROM | SRAM |
| `8000h–FFFFh` | SRAM | SRAM |
| Reset vector `0000h` | ROM | SRAM (must contain valid startup code) |
| RAM available in hardware map | 32 KiB | 64 KiB |

| Port range | Peripheral | Decoder output |
|---|---|---|
| 00h–07h | WD8250 UART | Y0 |
| 08h–0Fh | 82C55 PPI | Y1 |
| 10h–17h | 74HC273 CONTROL latch | Y2 |
| 18h–1Fh | HD44780 LCD | Y3 |
| 20h–27h | LEDs | Y4 |
| 28h–2Fh | Switches / 74HC244 | Y5 |
| 30h–37h | Expansion A | Y6 |
| 38h–3Fh | Expansion B | Y7 |

### Peripherals
- UART: 1.8432 MHz clock, 115200 baud, 8N1, divisor 1.
- PPI: 82C55A with three 8-bit general-purpose ports. Mode 0 input and output tests passed on hardware (2026-12-06). The main monitor configures all 24 lines as inputs at startup, disabling their output drivers while the input bus holders remain active.
- LCD display.
- 8 bit Switches for general purpose.
- 8 bit LEDs for general purpose.

### Boot and monitor

The current ROM startup configures PPI inputs and performs LCD/banner display, UART initialization, CRC verification, a lower-SRAM test and selected resident-monitor copying. It then disables ROM through the control latch and continues at the same copied low-SRAM address. The RAM-only monitor tests `1000h–FFFFh` before presenting its prompt. The RAM-only transition is **CONFIRMED** on hardware (2026-11-15): the board reported `ROM OK CRC:E711`, `RAM OK`, `RAM-only OK`, and `Z80>`.

After initialization, the monitor reports the ROM CRC and RAM test result on the serial console, then displays the command prompt:

![Z80 monitor startup output](docs/images/serial_boot.svg)

The monitor's `help` command lists the available console commands:

![Z80 monitor help output](docs/images/serial_help.svg)

### ROM CRC
CRC-16/CCITT-FALSE, initial value FFFFh, polynomial 1021h, MSB-first; covers bytes 0000h–7FFDh; CRC stored at 7FFEh–7FFFh. ROM image is padded to 32768 bytes.

## Programming workflow

The firmware workflow has two paths: creating and programming the boot ROM, and loading test or application binaries into SRAM.

### Build and program the ROM

1. Assemble the monitor ASM source with `z80asm` to produce a raw binary.
2. Run `firmware/utils/make_rom.py` on that binary. It pads the image to 32 KiB, calculates the CRC-16/CCITT-FALSE value and stores it in the final two bytes.
3. Program the generated CRC image (not the raw assembler output) into the AT28C256 using the T48 programmer and Minipro.

Example commands (run from the repository root):

```sh
z80asm -o firmware/monitor/monitor.bin firmware/monitor/monitor.asm
python3 firmware/utils/make_rom.py firmware/monitor/monitor.bin firmware/monitor/monitor_CRC.bin
minipro -p AT28C256 -w firmware/monitor/monitor_CRC.bin -s
```

### Serial console

A serial terminal can be opened with `screen` at 115200 baud:

```sh
screen /dev/ttyUSB0 115200
```

Replace `/dev/ttyUSB0` with the serial device assigned to the board if it differs. To exit `screen`, press `Ctrl+A`, then `K`, then confirm with `Y`.

### Load a binary into SRAM over UART

1. Assemble the test or application ASM source into a binary.
2. Connect to the board's UART (115200 baud, 8N1).
3. Run `firmware/utils/sendbin.py` with the serial device, hexadecimal load address and binary filename. The script asks the monitor to receive the file, waits for `READY`, transfers the binary and waits for `loadbin complete`.

Example:

```sh
python3 firmware/utils/sendbin.py /dev/ttyUSB0 1000 SWITCHES_monitor.bin
```

After the confirmed RAM-only transition, the utility accepts load addresses from `1000h` through `FFFFh` and prevents transfers from crossing `FFFFh`, preserving the resident monitor area below `1000h`. The basic `loadbin` protocol is confirmed; the command validation suite passed on 2026-12-23.

Requirements: `z80asm`, Python 3, `pyserial` and `minipro` (with a T48 programmer for EEPROM programming).

See the [monitor firmware README](firmware/monitor/README.md) for the detailed commands, script behavior and implementation notes.

## Validated status
Reset, ROM fetch, execution, HALT, ROM/RAM decoding, LCD, UART, switches and LEDs. Available troubleshooting tools: multimeter, continuity checks, switches and LEDs; no oscilloscope or logic analyzer.

## Documentation
- [Component datasheets and Z80 instruction references](hardware/datasheets.md)
- [Master project context](PROJECT_CONTEXT.md)
- [Memory map](architecture/memory_map.md)
- [Memory decoder](architecture/memory_decoder.md)
- [I/O map](architecture/io_map.md)
- [Boot sequence](architecture/boot_sequence.md)
- [UART](architecture/uart.md)
- [LCD](architecture/lcd.md)
- [Hardware notes](hardware/hardware_notes.md)
- [Prompts](prompts/README.md)
- [Changelog](CHANGELOG.md)

**Status labels:** CONFIRMED = validated; PROPOSED = not implemented; PENDING = requires review or testing. Avoid unnecessary changes to the fabricated PCB.

## CP/M development

The validated general-purpose monitor loads standalone programs and operating systems into RAM through UART. CP/M is under development as a separate RAM-loaded system. See [CP/M bring-up](firmware/cpm/README.md).
