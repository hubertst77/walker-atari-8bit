#!/usr/bin/env python3
"""Check loaded XEX segments and the actual Mad-Pascal BSS against video RAM."""

from pathlib import Path
import re
import struct
import sys

RESERVED = [
    ("DLI/SIO", 0x0680, 0x07FF),
    ("BUF1",   0x0800, 0x1E87),
    ("PMG",    0x9800, 0x9FFF),
    ("SCREEN", 0xA000, 0xB68F),
    ("HUD",    0xB800, 0xBBBF),
    ("DL",     0xBC00, 0xBE1E),
    ("KERNEL", 0xC000, 0xFFFF),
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
        if (s, e) == (0xA000, 0xBBDF):
            continue  # moved under the OS ROM before the screen is cleared
        if (s, e) == (0x9800, 0x9ACF):
            continue  # the train, below the missiles
        if 0x9B00 <= s and e <= 0x9FFF:
            continue  # runs once, before the players are cleared
        for name, rs, re_ in RESERVED:
            if not (e < rs or s > re_):
                raise AssertionError(
                    f"MEMORY OVERLAP: segment ${s:04X}..${e:04X} collides with {name} ${rs:04X}..${re_:04X}!"
                )
    assert (0xA000, 0xBBDF, 7136) in segs, "Missing high RAM segment"
    assert runad is not None, "Missing RUNAD ($02E0) vector in XEX!"
    # Check RUNAD points inside a loaded segment
    assert any(s <= runad <= e for s, e, _ in segs), f"RUNAD ${runad:04X} outside all segments!"
    listing = Path(path).with_suffix(".lst").read_text(errors="replace")
    data = re.search(r"DATA: \$([0-9A-Fa-f]+)\.\.\$([0-9A-Fa-f]+)", listing)
    assert data is not None, "Missing resolved DATA interval in the MADS listing"
    data_start, data_limit = (int(value, 16) for value in data.groups())
    assert 0x2000 <= data_start <= data_limit <= 0x9800, (
        f"DATA/BSS collision: ${data_start:04X}..${data_limit - 1:04X}"
    )
    print(f"[PASS] xex memmap: valid RUNAD and DATA/BSS "
          f"${data_start:04X}..${data_limit - 1:04X} below PMG")


if __name__ == "__main__":
    main()
