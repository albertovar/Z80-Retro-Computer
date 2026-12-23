# PCB revision status

## Current hardware — CONFIRMED (2026-12-23)

The assembled board runs the validated monitor 1.01.01 and native CP/M 2.2 at 8 MHz. The operator confirms that the current KiCad schematics in [hardware/schematic](../schematic/) include all hardware modifications implemented on that board.

The current schematics are the authoritative circuit design. The existing `CPU.kicad_pcb`, exported BOM, Gerbers and drill files represent the earlier board revision. The original DRC result applies to that revision.

## Next board revision — PENDING

1. Synchronize the PCB layout from the current schematics.
2. Incorporate all validated track and logic-gate modifications. Known examples include the U9 SRAM A15 gate, switch read-enable logic and the 8 MHz CPU crystal. Review every schematic-to-layout difference.
3. Review routing, component placement and copper zones, and run ERC and DRC.
4. Regenerate the BOM, Gerbers and drill files from the updated design.
5. Order and validate the newly fabricated board.

Keep editable KiCad sources and manufacturing outputs identifiable by revision.
