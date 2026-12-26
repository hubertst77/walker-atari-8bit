#!/usr/bin/env python3
"""Automated ATR disk image format and catalog integrity validator."""
import os
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def validate_atr(path: str, expect_engine: bool = False):
    assert os.path.exists(path), f"Missing ATR: {path}"
    file_size = os.path.getsize(path)
    with open(path, "rb") as f:
        hdr = f.read(16)
        assert len(hdr) == 16, "Truncated ATR header"
        magic, wpars, secsize, bthigh = struct.unpack("<HHHB", hdr[:7])
        assert magic == 0x0296, f"Invalid ATR magic: 0x{magic:04x}"
        assert (secsize, file_size) == (128, 16 + 1040 * 128), f"Not enhanced density: sector size: {secsize}"
        payload_bytes = ((bthigh << 16) | wpars) * 16
        assert file_size == 16 + payload_bytes, (
            f"ATR size mismatch: file={file_size}, header=16+{payload_bytes}"
        )

        # Boot sector 1 sanity
        boot1 = f.read(128)
        assert len(boot1) == 128, "Truncated boot sector 1"
        bflag, brcnt, bldadr, biad = struct.unpack("<BBHH", boot1[:6])
        assert brcnt >= 1, "BRCNT must be >= 1"
        assert 0x0400 <= bldadr <= 0xBFFF, f"Invalid boot load addr: ${bldadr:04X}"
        assert 0x0400 <= biad <= 0xBFFF, f"Invalid boot init addr: ${biad:04X}"

        # Sector 4 catalog 'WLK1'
        f.seek(16 + 3 * 128)
        cat = f.read(256)
        assert cat[:4] == b"WLK1", f"Bad catalog magic: {cat[:4]!r}"
        count = cat[4]
        assert count >= 1, f"Too few entries in WLK1 catalog: {count}"

        max_sectors = 519               # pages of two sectors, 2n and 2n + 1
        used_sectors = {1, 2}
        names = []
        for i in range(count):
            name8, start_s, cnt_s, blen = struct.unpack("<8sHHI", cat[8 + i * 16 : 8 + (i + 1) * 16])
            name = name8.decode("ascii").strip()
            names.append(name)
            assert start_s >= 3, f"{name}: start page {start_s} < 3"
            assert start_s + cnt_s - 1 <= max_sectors, f"{name}: overflows disk ({start_s + cnt_s - 1} > {max_sectors})"
            assert blen <= cnt_s * 256, f"{name}: byte len {blen} > allocated {cnt_s * 256}"
            for s in range(start_s, start_s + cnt_s):
                assert s not in used_sectors, f"{name}: overlapping page {s}"
                used_sectors.add(s)

        required = {"ZONES"}
        missing = required - set(names)
        assert not missing, f"Missing required catalog entries: {missing}"
        if expect_engine:
            assert "ENGINE" in names, "Missing ENGINE entry in bootable ATR"
            assert names[1] == "ZONES", "The game reads the second catalog entry"
            start = struct.unpack("<H", cat[32:34])[0]
            f.seek(16 + 128 * (2 * start - 1))
            campaign = open(os.path.join(ROOT, "assets_bin/campaign.bin"), "rb").read()
            assert f.read(len(campaign)) == campaign, "zones on the disk differ"

    print(f"[PASS] atr: {os.path.basename(path)} valid ({count} entries, {len(used_sectors)}/{max_sectors} pages, {file_size} B)")


def main():
    atr_path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "build", "walker.atr")
    expect_engine = "--expect-engine" in sys.argv
    validate_atr(atr_path, expect_engine=expect_engine)


if __name__ == "__main__":
    main()
