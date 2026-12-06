# Firmware Tests

Record planned/executed/passed/failed/inconclusive status, expected and actual behavior. Never mark a test passed without hardware evidence.

## 82C55A Mode 0 tests

Both standalone ROMs start at 0000h in standard memory mode. The current board runs at 8 MHz. The LCD shows `-Z80 mainboard-` on line 1. The output test shows `PPI test output` on line 2.

| 82C55A register | I/O address |
|---|---|
| Control | 0Bh |
| Port A | 08h |
| Port B | 09h |
| Port C | 0Ah |

### Output test — CONFIRMED (2026-12-06)

[`PPI_monitor_output.asm`](PPI_monitor_output.asm) writes 80h to configure all 24 lines as Mode 0 outputs. One LED lights at a time for about 100 ms. The sweep starts at PC7, continues through PC0, PB7–PB0, and PA7–PA0, then reverses and repeats. The operator confirmed the bidirectional sweep on the board. The earlier static test lit all 24 LEDs with FFh on each port. Pressing reset turned the LEDs off, and they lit again after startup.

### Input test — CONFIRMED (2026-12-06)

The operator confirmed that the monitor reads the PPI ports and updates the LCD live.

[`PPI_monitor_read.asm`](PPI_monitor_read.asm) writes 9Bh to configure all 24 lines as Mode 0 inputs. It reads A, B and C in that order and refreshes the six uppercase hexadecimal digits on LCD line 2 about every 100 ms. For example, A=12h, B=34h and C=56h display as `PPI test  123456`. Use defined input levels with a common board ground for reproducible readings.

A blinking dot at the end of line 1 indicates that the display refresh loop is running. The 82C55A can hold unconnected inputs high after reset. To check for a live reading, disconnect the LED harness and pull one bit 0 input at a time to board ground through a 1 kΩ resistor. With the other bits reading high, expect `FEFFFF` for PA0, `FFFEFF` for PB0, and `FFFFFE` for PC0.

### Build and program

Run from the repository root. Set `monitor` to `PPI_monitor_output` or `PPI_monitor_read`.

```sh
monitor=PPI_monitor_output
z80asm -o "/tmp/${monitor}.bin" "firmware/tests/${monitor}.asm"
python3 firmware/utils/make_rom.py "/tmp/${monitor}.bin" "firmware/tests/${monitor}_ROM.bin"
minipro -p AT28C256 -w "firmware/tests/${monitor}_ROM.bin" -s
```

## ROM-to-RAM transition — CONFIRMED (2026-11-15)

`firmware/monitor/monitor.asm` copies the RAM-resident monitor, writes `01h` to the control latch at port 10h, and then continues in RAM-only mode.

Observed serial sequence after programming the generated ROM image:

1. Normal LCD, LED/switch and UART startup output.
2. A valid `ROM OK CRC:` line.
3. `RAM OK` after the lower physical SRAM test through the 8000h alias.
4. `RAM-only OK` after the post-transition 1000h–FFFFh test.
5. A working `Z80>` prompt.

This confirms the lower physical SRAM test through the 8000h alias, the Q0/U9 ROM-to-RAM switch, the first instruction fetch from low SRAM, and the post-transition 1000h–FFFFh RAM test.

## RAM-resident monitor commands — PARTIALLY CONFIRMED (2026-11-15)

- **CONFIRMED:** `help` printed the command list.
- **CONFIRMED:** `dump 012f 018e` displayed the copied resident code, and line endings were correct after `CRLF_TEXT` was included in the resident text copy.
- **CONFIRMED:** `load 1000` stored `EEh FFh`; `dump 1000 1001` displayed those bytes. Entering `exit` produced the expected `load data error` because only `.` terminates interactive input.
- **CONFIRMED:** loading `76h` at 1000h and executing `go 1000` halted the Z80 as expected; a halted program does not return to the monitor prompt.
- **CONFIRMED:** `loadbin 1000 0002` issued `READY`, completed successfully, and `dump 1000 1001` returned `31h 31h`.
- **CONFIRMED boundary cases:** `load 0fff` returned `load range error`; `load ffff` stored `A5h` and completed with `.`; `dump ffff ffff` returned `A5h`; and `loadbin 0fff 0001` returned `load range error` without entering receive mode.
- **CONFIRMED upper `loadbin` endpoint:** `sendbin.py` transferred one byte (`A5h`) with `loadbin FFFF 0001`; the monitor returned `READY` and `loadbin complete`, and `dump ffff ffff` returned `A5h`.
- **CONFIRMED multi-byte upper `loadbin` endpoint:** `sendbin.py` transferred `A5h 5Ah` with `loadbin FFFE 0002`; the monitor returned `READY` and `loadbin complete`, and `dump fffe ffff` returned `A5h 5Ah`.
- **CONFIRMED crossing rejection:** `loadbin FFFF 0002` and `loadbin FFFE 0003` both returned `load range error` without entering receive mode.
- **CONFIRMED `dump` ordering check:** `dump ffff 0000` returned `syntax error`.
- **PENDING:** validate that `loadbin AAAA 0000` returns `load range error` without `READY`. The firmware checks zero length before entering the receive loop. Validate the remaining command boundaries after this check. `load` and `loadbin` must accept 1000h–FFFFh and reject addresses below 1000h or transfers crossing FFFFh.

If the serial output stops after `RAM OK`, check the Q0 level, the U9 A15 gate connections, and the first fetch after the control-latch write before changing the firmware design.
