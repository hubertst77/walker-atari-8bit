#!/usr/bin/env python3
"""Create a bootable Atari 8-bit .atr disk image (no DOS overhead).

The disk is in enhanced density: 1040 sectors of 128 bytes, 130 KB, readable by
every drive from the Atari 1050 on. The catalog and the game count in pages of
256 bytes: page n is made of the sectors 2n and 2n + 1. Sectors 1 and 2 boot.

Directory table is placed at Sector 4 (page 2):
  Header (4 bytes): magic 'WLK1'
  Entry count (1 byte)
  Reserved (3 bytes)
  Entries (16 bytes each):
    name (8 bytes ASCII, padded with spaces)
    start_page (2 bytes LE)
    page_count (2 bytes LE)
    byte_length  (4 bytes LE)
"""
import argparse
import os
import struct
import sys

ATR_MAGIC = 0x0296  # standard Nick Kennedy ATR magic word


def make_atr_header(total_image_bytes: int, sector_size: int) -> bytes:
    paragraphs = total_image_bytes // 16
    w_pars = paragraphs & 0xFFFF
    bt_pars_high = (paragraphs >> 16) & 0xFF
    return struct.pack("<HHHBB8x", ATR_MAGIC, w_pars, sector_size, bt_pars_high, 0)


SECTORS = 1040
SECTOR = 128
PAGE = 2 * SECTOR
PAGES = SECTORS // 2          # pages 1 .. 519, sector 1040 stays free


def page_offset(page: int) -> int:
    return (2 * page - 1) * SECTOR


def build_atr(out_path: str, xex_path: str | None, blobs: list[tuple[str, bytes]], bootloader_path: str | None = None):
    total_bytes = SECTORS * SECTOR
    img = bytearray(total_bytes)

    def write_page(page: int, payload: bytes):
        off = page_offset(page)
        img[off:off + PAGE] = payload[:PAGE].ljust(PAGE, b"\x00")

    if bootloader_path and os.path.exists(bootloader_path):
        with open(bootloader_path, "rb") as f:
            boot_data = f.read()
        if len(boot_data) > PAGE:
            raise RuntimeError(f"The boot loader has {len(boot_data)} bytes, two sectors hold {PAGE}")
        img[:len(boot_data)] = boot_data
    else:
        # Minimal boot sector placeholder
        img[:7] = struct.pack("<BBHHB", 0, 1, 0x0600, 0x0606, 0x60)

    # Page 2 is the catalog
    next_page = 3
    entries = []

    engine_load = 0x2000
    engine_run = 0x2000
    if xex_path and os.path.exists(xex_path):
        with open(xex_path, "rb") as f:
            xex = f.read()
        pos = 0
        segs = []
        runad = None
        while pos < len(xex):
            if xex[pos:pos + 2] == b"\xff\xff":
                pos += 2
                continue
            start, end = struct.unpack("<HH", xex[pos:pos + 4])
            pos += 4
            ln = end - start + 1
            payload = xex[pos:pos + ln]
            pos += ln
            if start == 0x02E0 and ln == 2:
                runad = struct.unpack("<H", payload)[0]
            elif start < 0x2000:
                pass  # INITAD and its stub: boot code turns BASIC off itself
            else:
                segs.append((start, end, payload))
        if segs:
            min_a = min(s for s, _, _ in segs)
            max_e = max(e for _, e, _ in segs)
            flat = bytearray(max_e - min_a + 1)
            for s, _, pl in segs:
                flat[s - min_a:s - min_a + len(pl)] = pl
            engine_load = min_a
            engine_run = runad if runad is not None else min_a
            blobs = [("ENGINE  ", bytes(flat))] + blobs

    for idx_e, (name, data) in enumerate(blobs):
        name8 = name.upper().encode("ascii")[:8].ljust(8, b" ")
        pcount = (len(data) + PAGE - 1) // PAGE
        if next_page + pcount > PAGES:
            raise RuntimeError(
                f"Disk overflow writing {name}: needs page {next_page + pcount - 1}, the last one is {PAGES - 1}"
            )
        for i in range(pcount):
            chunk = data[i * PAGE:(i + 1) * PAGE]
            write_page(next_page + i, chunk)
        # For entry 0 (ENGINE), store RUNAD in bytes 12..13 for bootloader.asm
        meta_len = engine_run if (idx_e == 0 and name8 == b"ENGINE  ") else len(data)
        entries.append((name8, next_page, pcount, meta_len))
        next_page += pcount

    # Write catalog directory to page 2
    dir_buf = bytearray(b"WLK1")
    dir_buf.append(len(entries))
    dir_buf.extend(struct.pack("<HB", engine_load, 0))
    for name8, start_s, count_s, blen in entries:
        dir_buf.extend(struct.pack("<8sHHI", name8, start_s, count_s, blen))
    if len(dir_buf) > SECTOR:
        raise RuntimeError(f"Directory overflows page 2 ({len(dir_buf)} > {SECTOR})")
    write_page(2, bytes(dir_buf))

    header = make_atr_header(total_bytes, SECTOR)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(header)
        f.write(img)

    print(f"Wrote {out_path}: {len(entries)} entries, {next_page}/{PAGES} pages used")


def collect_assets(assets_root: str, pictures: bool) -> list[tuple[str, bytes]]:
    """Four zones, read by LoadZone in walker.pas (second catalog entry), then the title and
    the victory picture for ShowPicture. A disk without them starts right in the game."""
    blobs = []
    for name, file in [("ZONES", "campaign.bin")] + [("PICTURES", "pictures.bin")] * pictures:
        with open(os.path.join(assets_root, file), "rb") as f:
            blobs.append((name, f.read()))
    if pictures:
        blobs.append(("SCORE", bytes(256)))        # right behind the pictures: SaveBest writes here
    return blobs


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser()
    ap.add_argument("--xex", default=None)
    ap.add_argument("--bootloader", default=None)
    ap.add_argument("--assets", default=os.path.join(root, "assets_bin"))
    ap.add_argument("--out", default=os.path.join(root, "build", "walker_data.atr"))
    ap.add_argument("--no-pictures", action="store_true", help="disk for the tests: no title to click away")
    args = ap.parse_args()
    blobs = collect_assets(args.assets, not args.no_pictures)
    if args.xex:                                   # behind the zones: see Overlay in walker.pas
        with open(os.path.join(os.path.dirname(args.xex), "overlay.bin"), "rb") as f:
            blobs[0] = (blobs[0][0], blobs[0][1] + f.read())
    build_atr(args.out, args.xex, blobs, bootloader_path=args.bootloader)


if __name__ == "__main__":
    main()
