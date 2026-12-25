#!/usr/bin/env python3
"""Append BERLINB to the program file as a segment at $A000 (screen RAM during loading).

InstallKernel moves it under the OS ROM, so ATR and XEX both hold the whole campaign."""
from pathlib import Path
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]


def main():
    xex = Path(sys.argv[1])
    data = (ROOT / 'assets_bin/berlin_b_strip.bin').read_bytes()
    assert len(data) == 5120, len(data)
    segment = struct.pack('<HH', 0xA000, 0xA000 + len(data) - 1) + data
    image = xex.read_bytes()
    assert not image.endswith(segment), 'panorama already appended'
    xex.write_bytes(image + segment)


if __name__ == '__main__':
    main()
