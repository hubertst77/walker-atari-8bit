#!/usr/bin/env python3
"""Append the high RAM block (walker players, panorama, street) to the program file as a segment at $A000 (screen RAM during loading).

A short INIT stub switches BASIC off first, otherwise the data would hit its ROM.

InstallKernel moves it under the OS ROM, so ATR and XEX both hold the whole campaign."""
from pathlib import Path
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]


def take_overlay(image):
    """Split off what runs at $0800 (LoadZone and ShowPicture): only a game with a disk needs it."""
    keep, overlay, pos = bytearray(image[:2]), bytearray(768), 2
    while pos < len(image):
        head = pos
        if image[pos:pos + 2] == b'\xff\xff':
            pos += 2
        start, end = struct.unpack('<HH', image[pos:pos + 4])
        pos += 4 + end - start + 1
        if 0x0800 <= start < 0x0B00:
            assert end < 0x0B00
            overlay[start - 0x0800:end - 0x0800 + 1] = image[pos - (end - start + 1):pos]
        else:
            keep += image[head:pos]
    assert any(overlay), 'no overlay found'
    return bytes(keep), bytes(overlay)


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
    image, overlay = take_overlay(xex.read_bytes())
    xex.with_name('overlay.bin').write_bytes(overlay)        # make_atr.py puts it behind the zones
    assert not image.endswith(segment), 'block already appended'
    xex.write_bytes(image + segment)


if __name__ == '__main__':
    main()
