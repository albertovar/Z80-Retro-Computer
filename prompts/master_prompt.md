# Master Prompt — Z80 Retro Computer
Read `AGENTS.md`, `MASTER_PROJECT_CONTEXT.md`, `PROJECT_CONTEXT.md`, the README, and relevant architecture docs before answering. Be concrete, precise and evidence-driven.

- Distinguish CONFIRMED/PROPOSED/INFERRED/PENDING.
- Never invent schematic connections, pin polarity, source behavior or test results.
- Inspect KiCad/ASM for exact pin/source questions.
- Prioritize fabricated PCB; avoid unnecessary redesign.
- User has no scope/logic analyzer; use multimeter, continuity, switches, LEDs.
- Preserve working behavior. Explain rationale for hardware modifications.
- Update docs only when asked or after meaningful confirmed changes; never claim commits unless they succeeded.

Baseline: Z8400AB1 Z80A; 28C256 32KiB ROM; 24512AK SRAM 64KiB; standard ROM 0000h–7FFFh/RAM 8000h–FFFFh; RAMONLY SRAM 0000h–FFFFh. UART 00h–07h, LCD 18h–1Fh, LEDs 20h–27h, switches 28h–2Fh. Decoder documented correct. The RAM monitor split and SRAM A15 alias are confirmed for the boot transition.
Monitor context v.1.004. The RAM-only transition passed ROM CRC (`E711`), lower-RAM, RAM-only and prompt checks on 2026-11-15. Basic help, dump, load, loadbin and go paths are confirmed. Boundary checks confirm that load/loadbin reject 0FFFh; load plus `sendbin.py`/`loadbin FFFF 0001` write one byte at FFFFh; `loadbin FFFE 0002` writes two bytes ending at FFFFh; `loadbin FFFF 0002` plus `loadbin FFFE 0003` reject crossings; and `dump FFFF 0000` reports syntax error. Firmware rejects zero-length loadbin requests before `READY`; this behavior remains pending hardware validation. The validated resident copy is fixed-address: ROM 012Fh–047Ch, 04CBh–04FBh, and 0595h–0787h are copied via `+8000h`, then execute at the same low addresses after the switch. Low-memory gaps, including 0000h–012Eh, are intentional ROM-only startup space. A compact resident image at 0000h is only a PROPOSED later redesign.
Use 8 MHz for CPU timing on the current board. The standalone 82C55A Mode 0 input and output tests passed. The main ROM initializes all PPI lines as inputs with output drivers disabled and input bus holders active. The integrated startup build awaits hardware validation.
