# CP/M bring-up

The general-purpose monitor 1.01.01 (CRC 3937h) is the validated system loader. CP/M will be a separate RAM-loaded operating system started with the existing `loadbin` and `go` commands. Its boot, BIOS and storage code belong in this directory.

## System design

The first native build uses the original Digital Research CP/M 2.2 CCP and BDOS from the brouhaha/cpm22 source archive. The source files and their redistribution license are preserved under `upstream/` at upstream revision `01018abbccce0bdf4874b0b2ed1a048c5fcc2987`. The board-specific BIOS uses the WD8250 at 00h–07h for serial console I/O at 115200 baud. CP/M expects vectors at 0000h and 0005h, and ordinary transient programs start at 0100h. After the loader starts, CP/M takes ownership of that RAM, including the low addresses occupied by the monitor. A hardware reset restores the monitor from EEPROM. Its startup RAM test clears the previous session.

The initial BIOS implements a 16 KiB volatile RAM disk with 128-byte sectors, 32 sectors per track, 1 KiB allocation blocks and 32 directory entries. One allocation block is reserved for the directory, leaving 15 KiB for files. The RAM-loadable image now includes the initial disk contents at C000h–FFFFh. Cold boot uses those contents and warm boot preserves changes. The distributed image starts with an empty disk. Host files can be included at build time. Persistent storage requires a further design decision. No disk controller or disk protocol has yet been validated.

References:

- [Digital Research CP/M 2.2 Alteration Guide](https://bitsavers.trailing-edge.com/pdf/digitalResearch/cpm/2.2/CPM_2.2_Alteration_Guide_1979.pdf)
- [CP/M 2.2 CCP and BDOS source archive](https://github.com/brouhaha/cpm22)
- [CP/Mish source and build documentation](https://github.com/davidgiven/cpmish)

## Native CP/M 2.2

The page-zero vectors and transient entry at 0100h were first confirmed on the physical board on 2026-12-23.

Status: CONFIRMED (2026-12-23). The physical board booted native CP/M 2.2, displayed the A> prompt, and DIR returned NO FILE. The operator also ran SAVE 1 TEST.COM and DIR listed TEST.COM, confirming file creation and directory updates. Ctrl+C returned to the A> prompt and a subsequent DIR still listed TEST.COM, confirming warm boot preserves the RAM disk. ERA TEST.COM removed the file and DIR returned NO FILE, confirming deletion. The operator loaded the 60 KiB seeded image, booted CP/M, listed HELLO.COM, executed HELLO and observed the expected message and A> prompt. This confirms native COM loading and execution from the RAM disk. Emulator validation passed on 2026-12-23 using Z80EX. Cold boot reached A>, DIR reported an empty disk, SAVE created a file, a standard COM program executed and returned through warm boot, and ERA removed the file.

The current raw image loads at 1000h–FFFFh (60 KiB) and begins with a jump to the BIOS cold boot entry.

| Address range | Purpose |
|---|---|
| 0000h–00FFh | CP/M page zero and default buffers |
| 0100h–83FFh | Transient program area before CCP |
| 8400h–8BFFh | CCP |
| 8C00h–99FFh | BDOS |
| 9A00h–9FFFh | Custom BIOS |
| A000h–B5FFh | Pristine CCP/BDOS copy for warm boots |
| B600h–BFFFh | BIOS stack and free space |
| C000h–FFFFh | 16 KiB RAM disk |

### Load the prebuilt image

Reset the board to restore the monitor and close the terminal before transferring.

```sh
python3 firmware/utils/sendbin.py /dev/ttyUSB0 1000 firmware/cpm/cpm22.bin
```

Open the terminal and execute `go 1000`. Expect:

```text
Z80 CP/M 2.2 - 16K RAM disk

A>
```

Run `DIR` and expect `NO FILE` with the distributed empty disk image. Hardware reset restores the monitor and erases the volatile disk.

### Rebuild

The original 8080 CCP and BDOS use Macro Assembler AS (ASL and P2BIN). The board-specific assembly uses the existing z80asm workflow. The Python build packs all four components and a 16 KiB initialized RAM disk into one raw image. Use repeatable `--file` arguments to include host files with 8.3 names.

```sh
python3 firmware/cpm/build_cpm.py --asl /path/to/asl --p2bin /path/to/p2bin
```

The build used [Macroassembler AS](https://github.com/Macroassembler-AS/asl-releases) upstream revision `c7155b4fd3d33110f0eb098dede4295a8c008772`. If both tools are in PATH, the two options can be omitted.

## LCD version banner

The CP/M BIOS updates the second LCD line to `CP/M 2.2` (padded to 16 characters) at cold and warm startup. The first line continues to show the board title initialized by the monitor. The BIOS uses control latch values 01h for commands and 03h for data to preserve RAM-only mode. The monitor ROM is unchanged. Z80EX verified the LCD write sequence and RAM-only control bit. **CONFIRMED (2026-12-23):** The operator observed the CP/M version banner on the physical LCD after starting CP/M.

## Next milestones

1. Choose and implement persistent storage.

The seeded build passed Z80EX emulation: DIR listed HELLO.COM, HELLO printed its message, warm boot preserved the file, and SAVE and ERA operated correctly. The seeded image and HELLO.COM execution also passed on the physical board on 2026-12-23.
