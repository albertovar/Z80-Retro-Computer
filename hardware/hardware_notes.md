# Hardware Notes

## PCB
KiCad 10.0.4 macOS. PCB fabricated. Freerouting 2.2.4 fixed SES parse issue in 2.2.3. GND zone: select copper layer/net GND and refill B. F.Mask/B.Mask are solder-mask opening layers, not copper; include in Gerbers. Check layer, clearance, thermal, net/refill if GND appears unconnected.

The operator confirmed on 2026-12-23 that the current schematics contain all modifications implemented on the working board. The PCB layout and fabrication files still require synchronization with those schematics. The next revision must incorporate the previously tested track and logic changes. See [PCB revision status](pcb/README.md).

## CPU and clock

**CONFIRMED (2026-12-23):** The assembled board uses an installed 8 MHz CPU crystal. The operator purchased the DIP-40 Z80-compatible CPU from AliExpress, where it was advertised as an original 8 MHz part. Its authenticity and exact manufacturer/speed grade remain unverified. The monitor and CP/M tests passed at the current clock frequency. The schematic lists 8 MHz and the historical PCB/BOM entries list 4 MHz.

## Reset
RC/button/two 74HC14: RESET LOW normal/HIGH while pressed; RESET_INV HIGH normal/LOW during reset.
- Z80 RESET pin26 active-low ← RESET_INV
- 74HC273 MR active-low ← RESET_INV
- WD8250 MR pin35 active-high ← RESET
- 82C55 active-high reset ← RESET
- The 82C55A sets A, B and C to inputs at reset. Its port output drivers are disabled and its input bus holders can bias undriven pins high. Mode 0 input and output operation passed the standalone board tests on 2026-12-06.
Reset spans at least three full clock cycles.

## Bring-up
Reset→ROM fetch→execution→HALT validated. ROM/RAM selection, LCD, UART, switches, LED path tested.

## Practical troubleshooting
Use multimeter, continuity, LEDs, switches, manual reset/clock. State exact node, condition and expected voltage/polarity. No scope/logic analyzer available.

## EEPROM history
T48/Minipro successfully wrote/read/verified 28C256. Old manual experiment used 4.7k data pulldowns, switches to VCC and manual /WE pulse; symptom 1→FF is historical. If recurring, inspect CE/OE/WE, stable address/data, levels, polarity, pulldowns; don't assume delay alone.
