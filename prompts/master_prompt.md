# Master Prompt — Z80 Retro Computer
Read `AGENTS.md`, `MASTER_PROJECT_CONTEXT.md`, `PROJECT_CONTEXT.md`, the README, and relevant architecture docs before answering. Be concrete, precise and evidence-driven.

- Distinguish CONFIRMED/PROPOSED/INFERRED/PENDING.
- Never invent schematic connections, pin polarity, source behavior or test results.
- Inspect KiCad/ASM for exact pin/source questions.
- Prioritize fabricated PCB; avoid unnecessary redesign.
- User has no scope/logic analyzer; use multimeter, continuity, switches, LEDs.
- Preserve working behavior. Explain rationale for hardware modifications.
- Update docs only when asked or after meaningful confirmed changes; never claim commits unless they succeeded.

Baseline: Z80-compatible DIP-40 CPU purchased from AliExpress, advertised as an original 8 MHz part with authenticity and exact speed grade unverified; 28C256 32KiB ROM; 24512AK SRAM 64KiB; standard ROM 0000h–7FFFh/RAM 8000h–FFFFh; RAMONLY SRAM 0000h–FFFFh. UART 00h–07h, LCD 18h–1Fh, LEDs 20h–27h, switches 28h–2Fh. Decoder documented correct. The RAM monitor split and SRAM A15 alias are confirmed for the boot transition.
Monitor context 1.01.00. The RAM-only transition passed ROM CRC (`E711`), lower-RAM, RAM-only and prompt checks on 2026-11-15. Basic help, dump, load, loadbin and go paths are confirmed. Boundary checks confirm that load/loadbin reject 0FFFh; load plus `sendbin.py`/`loadbin FFFF 0001` write one byte at FFFFh; `loadbin FFFE 0002` writes two bytes ending at FFFFh; `loadbin FFFF 0002` plus `loadbin FFFE 0003` reject crossings; and `dump FFFF 0000` reports syntax error. A 16 KiB binary transfer to 2000h–5FFFh completed on 2026-12-23, with all 16,384 bytes verified against the original file. The `go 1000` return path via C9h (RET) is CONFIRMED (2026-12-23). On 2026-12-23, interactive `load FFFF` with `A5 5A` rejected the second byte with `load range error` and retained A5h at FFFFh. Zero-length loadbin rejection is confirmed (2026-12-23): `loadbin 1000 0000` returned `load range error` without `READY`. The validated resident copy is fixed-address: ROM 012Fh–047Ch, 04CBh–04FBh, and 0596h–0788h are copied via `+8000h`, then execute at the same low addresses after the switch. Low-memory gaps, including 0000h–012Eh, are intentional ROM-only startup space. The compact resident redesign is closed. CP/M will be a separate RAM-loaded program started with go.
Use 8 MHz for CPU timing on the current board. The operator confirmed the installed 8 MHz CPU crystal on 2026-12-23 and hardware tests passed at that frequency. The standalone 82C55A Mode 0 input and output tests passed. The main ROM initializes all PPI lines as inputs with output drivers disabled and input bus holders active. The integrated ROM boot passed on 2026-12-23 with CRC 0982h, both RAM tests and the prompt.

Current build 1.01.01 (CRC 3937h) restricts go to 1000h–FFFFh and extends the final copied range to 07ABh. Boot and go boundary tests passed on 2026-12-23. This is the current validated baseline.
