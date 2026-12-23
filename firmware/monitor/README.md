# Monitor Firmware

The authoritative monitor source is [`monitor.asm`](monitor.asm). The ROM-to-RAM transition, post-transition RAM test, `Z80>` prompt, and the basic `help`, `dump`, `load`, `loadbin`, and `go` command paths are **CONFIRMED** on hardware (2026-11-15). The command validation suite passed on 2026-12-23.

## Version 1.01.01 — CONFIRMED (2026-12-23)

The monitor restricts `go` to user RAM at 1000h–FFFFh. Addresses below 1000h return `go range error`. The existing syntax checks and the return via RET are preserved. The final copy range is 0596h–07ABh, with the transition at 0154h. ROM CRC is 3937h. Board tests confirmed boot, rejected execution in reserved memory, successful RET at both user endpoints and rejection of malformed arguments.

## PPI startup

At reset, the ROM writes 9Bh to the 82C55A control register at 0Bh before LCD initialization. Ports A, B and both halves of C are Mode 0 inputs with their output drivers disabled and their input bus holders active. The startup helper runs from ROM. The standalone input and output tests passed on hardware, and the integrated ROM boot passed on 2026-12-23 (version 1.01.00, CRC 0982h).

## Memory map

The computer supports two memory configurations. The selected configuration changes how the Z80's 64 KiB address space is mapped.

### Standard mode (ROM enabled)

| Z80 address range | Size | Device | Description |
|---|---:|---|---|
| `0000h–7FFFh` | 32 KiB | AT28C256 EEPROM | ROM is mapped at the bottom of the address space. Reset execution starts here. |
| `8000h–FFFFh` | 32 KiB | SRAM | RAM occupies the upper half of the address space. The first available RAM address is `8000h`. |

**Important:** `7FFFh` is still ROM in standard mode. The stack and writable data must be placed in RAM before using operations such as `CALL`, `PUSH`, or `RET`.

Before switching memory modes, startup code uses the physical lower SRAM through its `8000h–FFFFh` alias. This is not the runtime user-memory layout.

### RAM-only mode (ROM disabled)

| Z80 address range | Size | Device | Description |
|---|---:|---|---|
| `0000h–FFFFh` | 64 KiB | SRAM | SRAM is mapped across the entire Z80 address space; ROM is not visible. |

In RAM-only mode, the full 64 KiB address space is RAM. The confirmed boot layout reserves `0000h–0FFFh`: copied code and text occupy addresses below `0800h`, the command buffer is `0800h–087Fh`, variables end at `0888h`, and the private stack starts at `0FFFh`. User RAM is `1000h–FFFFh`.

### Memory-map comparison

| Feature | Standard mode | RAM-only mode |
|---|---|---|
| `0000h–7FFFh` | ROM | SRAM |
| `8000h–FFFFh` | SRAM | SRAM |
| Reset vector at `0000h` | ROM | SRAM (must contain valid startup code) |
| Total addressable RAM | 32 KiB | 64 KiB |
| `sendbin.py` supported load range | Startup-only alias; do not load user programs | `1000h–FFFFh` |

**Note:** `sendbin.py` follows the RAM-resident monitor layout and validates `1000h–FFFFh`; it rejects a transfer that crosses `FFFFh`.

## Build and ROM programming workflow

The following commands are taken from the user's shell history and represent the **known working workflow**.

### Assemble the monitor

From the directory containing the ASM source:

```sh
z80asm -o monitor.bin monitor.asm
```

A historical build also used listing output:

```sh
z80asm -l -o Z80_monitor.bin Z80_monitor.asm
```

- Tool: `z80asm`
- Input: monitor ASM source
- Output: raw binary (`.bin`)
- The listing option `-l` was used in an earlier command.

### Add ROM padding and CRC

The utility is in [`firmware/utils/make_rom.py`](../utils/make_rom.py).

```sh
python3 firmware/utils/make_rom.py monitor.bin monitor_CRC.bin
```

Run from the repository root (or adjust the script path if working from another directory). The utility takes the assembled program binary as input and creates the final ROM image as output. The input file (for example, `monitor.bin`) is **not** the file to program directly into the ROM; program the generated `monitor_CRC.bin` instead. The monitor firmware uses the stored CRC to check ROM integrity.

Example invocation:

```sh
python3 make_rom.py monitor.bin monitor_CRC.bin
```

The utility:
- Rejects input larger than 32766 bytes (7FFEh).
- Pads the program with `00h` bytes through address 7FFDh.
- Calculates CRC-16/CCITT-FALSE (initial value `FFFFh`, polynomial `1021h`, MSB-first) over `0000h–7FFDh`.
- Stores the CRC at `7FFEh–7FFFh`, MSB first.
- Produces a 32 KiB (`8000h`) ROM image.

### Program the AT28C256 using Minipro/T48

```sh
minipro -p AT28C256 -w monitor_CRC.bin -s
```

This is the command recorded in shell history. The `-s` option is used in the recorded workflow to accept the ROM image size.

## Load a binary into RAM over the serial port

The utility is [`firmware/utils/sendbin.py`](../utils/sendbin.py). It sends a binary file to the monitor over the UART and asks the monitor to store it in RAM.

After the confirmed ROM-to-RAM transition, user RAM begins at **`1000h`**.

Example (from the repository root):

```sh
python3 firmware/utils/sendbin.py /dev/ttyUSB0 1000 SWITCHES_monitor.bin
```

Arguments:
- `/dev/ttyUSB0`: serial port
- `1000`: load address, interpreted by the script as **hexadecimal** (`1000h`)
- `SWITCHES_monitor.bin`: binary file to transfer

Implementation details confirmed from `sendbin.py`:
- UART settings: 115200 baud, timeout 1 s, write timeout 10 s.
- Sends the monitor command `loadbin <address> <length>\r`, with address and byte count in four-digit hexadecimal.
- Waits up to 10 s for `READY` before sending the raw file bytes.
- Waits up to 30 s for the monitor's `loadbin complete` confirmation.
- Validates the load address is in `1000h–FFFFh` and that the transfer does not extend beyond `FFFFh`.
- Requires Python's `pyserial` module.

The current utility restricts transfers to `1000h–FFFFh`, preserving the RAM-resident monitor area at `0000h–0FFFh`.

## Tools used in the workflow

- `z80asm` — Z80 assembler
- Python 3 — runs `make_rom.py` and `sendbin.py`
- `pyserial` — serial port support for `sendbin.py`
- `minipro` — programs the AT28C256 through the T48
- Serial device such as `/dev/ttyUSB0` — target UART connection

For terminal access to the board:

```sh
screen /dev/ttyUSB0 115200
```

Exit `screen` with Ctrl+A, then K, then Y.

## Complete command sequence from shell history

ROM build/program:

```sh
z80asm -o monitor.bin monitor.asm
python3 firmware/utils/make_rom.py monitor.bin monitor_CRC.bin
minipro -p AT28C256 -w monitor_CRC.bin -s
```

RAM binary load:

```sh
z80asm -o SWITCHES_monitor.bin SWITCHES_monitor.asm
python3 firmware/utils/sendbin.py /dev/ttyUSB0 1000 SWITCHES_monitor.bin
```

## Python serial dependency

The transfer utility uses PySerial. If `serial.Serial` is missing and both `serial` and `pyserial` are installed in the active environment, remove the unrelated `serial` package and reinstall PySerial.

```sh
python3 -m pip uninstall serial
python3 -m pip install --force-reinstall --no-cache-dir pyserial==3.5
python3 -c "import serial; print(serial.Serial)"
```

This resolved the import failure during the 16 KiB transfer test on 2026-12-23.

## Documentation gaps / pending verification

- Record how to install `z80asm`, Python 3, `pyserial` and Minipro on the target Linux distribution.
- Confirm the exact assembler package/version and options.
