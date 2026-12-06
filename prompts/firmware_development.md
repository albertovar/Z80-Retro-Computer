# Prompt — Z80 Firmware
Inspect latest ASM and docs; confirm z80asm dialect, ORG, memory map, stack, I/O, clock, buffers and code boundaries. Preserve working behavior. Consider CALL/RET stack, flags, register preservation and wraparound.

For the confirmed RAM-monitor boot layout: 0000h–0FFFh is reserved and user memory is 1000h–FFFFh. Verify code+routines+vars+buffer+stack fit. Protect monitor from load/loadbin. UART remains initialized by ROM stage. LCD startup/CRC/UART init are ROM-only. The fixed-address copy is hardware-confirmed: copy 012Fh–047Ch, 04CBh–04FBh, and 0595h–0787h to their `+8000h` aliases; after the switch they run at the same low addresses, with continuation at 0154h. Do not regard zeroes at 0000h–012Eh as missing resident data. Basic help/dump/load/loadbin/go paths are confirmed; do not assume untested boundary behavior is safe. A compact monitor beginning at 0000h is PROPOSED work after full command validation, not a patch to the current design.

For a complete monitor program, provide complete source unless asked for patch; centralize VERSION_TEXT. v.1.004 is current. Include build/CRC/test instructions. Never claim assembled/tested unless actually done.
