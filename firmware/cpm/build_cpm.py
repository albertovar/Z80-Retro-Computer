#!/usr/bin/env python3
"""Build a native CP/M 2.2 RAM-loadable image for the Z80 Retro Computer."""

import argparse
from pathlib import Path
import re
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parent
LOAD_ADDRESS = 0x1000
CCP_ADDRESS = 0x8400
BDOS_ADDRESS = 0x8C00
BIOS_ADDRESS = 0x9A00
BACKUP_ADDRESS = 0xA000
DISK_ADDRESS = 0xC000
DISK_SIZE = 0x4000
BLOCK_SIZE = 1024
RECORD_SIZE = 128
DIRECTORY_ENTRIES = 32


def build_disk(files):
    """Create the BIOS's 16 KiB CP/M disk with user-zero files."""
    disk = bytearray([0xE5]) * DISK_SIZE
    names = set()
    next_block = 1  # Block zero contains the directory.

    for index, path in enumerate(files):
        if index >= DIRECTORY_ENTRIES:
            raise ValueError("RAM disk directory is full")
        filename = path.name.upper()
        if not re.fullmatch(r"[A-Z0-9_]{1,8}(?:\.[A-Z0-9_]{1,3})?", filename):
            raise ValueError(f"Invalid CP/M filename: {path.name}")
        if filename in names:
            raise ValueError(f"Duplicate CP/M filename: {filename}")
        names.add(filename)

        data = path.read_bytes()
        records = (len(data) + RECORD_SIZE - 1) // RECORD_SIZE
        blocks = (len(data) + BLOCK_SIZE - 1) // BLOCK_SIZE
        if next_block + blocks > DISK_SIZE // BLOCK_SIZE:
            raise ValueError(f"RAM disk is full: {filename}")

        name, _, extension = filename.partition(".")
        entry = bytearray(32)
        entry[1:9] = name.ljust(8).encode("ascii")
        entry[9:12] = extension.ljust(3).encode("ascii")
        entry[15] = records
        entry[16:16 + blocks] = bytes(range(next_block, next_block + blocks))
        disk[index * 32:(index + 1) * 32] = entry

        offset = next_block * BLOCK_SIZE
        record_bytes = records * RECORD_SIZE
        disk[offset:offset + record_bytes] = data.ljust(record_bytes, b"\x1a")
        next_block += blocks

    return disk


def run(*command):
    subprocess.run(command, check=True, cwd=ROOT)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--asl", default="asl", help="path to Macro Assembler AS")
    parser.add_argument("--p2bin", default="p2bin", help="path to AS binary converter")
    parser.add_argument("--file", type=Path, action="append", default=[],
                        help="include a file in the initial RAM disk (repeatable)")
    args = parser.parse_args()

    with tempfile.TemporaryDirectory() as work:
        temp = Path(work)
        sections = []
        for name, start, end in (
            ("ccp", CCP_ADDRESS, BDOS_ADDRESS),
            ("bdos", BDOS_ADDRESS, BIOS_ADDRESS),
        ):
            obj = temp / f"{name}.p"
            raw = temp / f"{name}.bin"
            run(args.asl, "-D", f"origin={start:x}h", "-o", str(obj),
                str(ROOT / "upstream" / f"{name}.asm"))
            run(args.p2bin, "-l", "$00", "-r", f"${start:04x}-${end - 1:04x}",
                str(obj), str(raw))
            data = raw.read_bytes()
            if len(data) != end - start:
                raise ValueError(f"{name} has unexpected size {len(data)}")
            sections.append((start, data))

        for name, start, limit in (
            ("cpm_loader", LOAD_ADDRESS, CCP_ADDRESS),
            ("cbios", BIOS_ADDRESS, BACKUP_ADDRESS),
        ):
            raw = temp / f"{name}.bin"
            run("z80asm", "-o", str(raw), str(ROOT / f"{name}.asm"))
            data = raw.read_bytes()
            if start + len(data) > limit:
                raise ValueError(f"{name} exceeds its allocated memory region")
            sections.append((start, data))

        sections.append((DISK_ADDRESS, build_disk(args.file)))
        end = DISK_ADDRESS + DISK_SIZE
        image = bytearray(end - LOAD_ADDRESS)
        for start, data in sections:
            offset = start - LOAD_ADDRESS
            image[offset:offset + len(data)] = data
        out = ROOT / "cpm22.bin"
        out.write_bytes(image)
        print(f"{out.name}: {len(image)} bytes at 1000h-{end - 1:04X}h")


if __name__ == "__main__":
    main()
