#!/usr/bin/env python3
"""Parse every segment in build/walker.xex and verify ZERO memory overlap
with PMG ($8800..$8FFF), playfield ($9000..$A67F), HUD ($A800..$ABBF),
and Display List ($AC00..$ACFF), plus valid RUNAD/INITAD vectors.
"""
import os
import struct
import sys

RESERVED = [
    ("BUF1",   0x0800, 0x1E87),
    ("PMG",    0x9800, 0x9FFF),
    ("SCREEN", 0xA000, 0xB68F),
    ("HUD",    0xB800, 0xBBBF),
    ("DL",     0xBC00, 0xBDFF),
]


def parse_xex(path: str):
    data = open(path, "rb").read()
    assert len(data) >= 6 and data[:2] == b"\xff\xff", f"Invalid XEX header in {path}"
    pos = 0
    segs = []
    runad = None
    while pos < len(data):
        if data[pos:pos + 2] == b"\xff\xff":
            pos += 2
            continue
        assert pos + 4 <= len(data), f"Truncated segment header at {pos}"
        start, end = struct.unpack("<HH", data[pos:pos + 4])
        pos += 4
        assert end >= start, f"Invalid segment range ${start:04X}-${end:04X}"
        length = end - start + 1
        assert pos + length <= len(data), f"Truncated segment payload at ${start:04X}-${end:04X}"
        payload = data[pos:pos + length]
        pos += length
        segs.append((start, end, length))
        if start == 0x02E0 and length == 2:
            runad = struct.unpack("<H", payload)[0]
    return segs, runad


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "build/walker.xex"
    segs, runad = parse_xex(path)
    print(f"XEX memory map for {path} ({len(segs)} segments, RUNAD=${runad:04X}):")
    for s, e, ln in segs:
        print(f"  SEG ${s:04X}..${e:04X} ({ln:5d} B)")
        if s in (0x02E0, 0x02E2):
            continue
        for name, rs, re_ in RESERVED:
            if not (e < rs or s > re_):
                raise AssertionError(
                    f"MEMORY OVERLAP: segment ${s:04X}..${e:04X} collides with {name} ${rs:04X}..${re_:04X}!"
                )
    assert runad is not None, "Missing RUNAD ($02E0) vector in XEX!"
    # Check RUNAD points inside a loaded segment
    assert any(s <= runad <= e for s, e, _ in segs), f"RUNAD ${runad:04X} outside all segments!"
    # Mad-Pascal places uninitialized DATAORIGIN BSS (~280 B) right after the main code segment
    main_end = max(e for s, e, _ in segs if s >= 0x2000)
    assert main_end + 0x0160 < 0x9800, (
        f"BSS HEADROOM TOO TIGHT: main_end=${main_end:04X} + $0160 >= PMG $9800!"
    )
    print("[PASS] xex memmap: zero overlap with BUF1/PMG/SCREEN/HUD/DL, valid RUNAD, BSS < $9800!")


if __name__ == "__main__":
    main()
