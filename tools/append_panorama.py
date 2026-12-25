#!/usr/bin/env python3
"""Append the high RAM block (walker players, panorama, street) to the program file as a segment at $A000 (screen RAM during loading).

A short INIT stub switches BASIC off first, otherwise the data would hit its ROM.

InstallKernel moves it under the OS ROM, so ATR and XEX both hold the whole campaign."""
from pathlib import Path
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]


def main():
    xex = Path(sys.argv[1])
    data = (ROOT / 'assets_bin/high_ram.bin').read_bytes()
    assert len(data) == 7136, len(data)  # ends below the GR.0 screen at $BC20
    # LDA $D301 / ORA #2 / STA $D301 / LDA #1 / STA BASICF / RTS
    stub = bytes((0xAD, 0x01, 0xD3, 0x09, 0x02, 0x8D, 0x01, 0xD3, 0xA9, 0x01, 0x8D, 0xF8, 0x03, 0x60))
    segment = struct.pack('<HH', 0x0600, 0x0600 + len(stub) - 1) + stub
    segment += struct.pack('<HHH', 0x02E2, 0x02E3, 0x0600)
    segment += struct.pack('<HH', 0xA000, 0xA000 + len(data) - 1) + data
    train = (ROOT / 'assets_bin/train.bin').read_bytes()      # shown from where it lands
    assert len(train) == 720
    segment += struct.pack('<HH', 0x9800, 0x9800 + len(train) - 1) + train
    image = xex.read_bytes()
    assert not image.endswith(segment), 'block already appended'
    xex.write_bytes(image + segment)


if __name__ == '__main__':
    main()
