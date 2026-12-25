#!/usr/bin/env python3
"""Create a bootable Atari 8-bit .atr disk image (no DOS overhead).

Supported layouts:
  - ssdd: 180 KB (720 sectors, sectors 1..3 = 128 B, sectors 4..720 = 256 B)
  - dsdd: 360 KB (1440 sectors, sectors 1..3 = 128 B, sectors 4..1440 = 256 B)

Directory table is placed at Sector 4:
  Header (4 bytes): magic 'WLK1'
  Entry count (1 byte)
  Reserved (3 bytes)
  Entries (16 bytes each):
    name (8 bytes ASCII, padded with spaces)
    start_sector (2 bytes LE, 1-based)
    sector_count (2 bytes LE)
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


def build_atr(out_path: str, layout: str, xex_path: str | None, blobs: list[tuple[str, bytes]], bootloader_path: str | None = None):
    if layout == "ssdd":
        total_sectors = 720
    elif layout == "dsdd":
        total_sectors = 1440
    else:
        raise ValueError(f"Unsupported layout: {layout}")

    sector_size = 256
    # Atari ATR standard for DD disks: sectors 1..3 are always 128 bytes in the file image!
    boot_bytes = 3 * 128
    data_sectors = total_sectors - 3
    total_bytes = boot_bytes + data_sectors * sector_size

    img = bytearray(total_bytes)

    def sector_offset(sec_1based: int) -> int:
        if sec_1based <= 3:
            return (sec_1based - 1) * 128
        return boot_bytes + (sec_1based - 4) * sector_size

    def write_sector(sec_1based: int, payload: bytes):
        max_len = 128 if sec_1based <= 3 else sector_size
        off = sector_offset(sec_1based)
        padded = payload[:max_len].ljust(max_len, b"\x00")
        img[off:off + max_len] = padded

    if bootloader_path and os.path.exists(bootloader_path):
        with open(bootloader_path, "rb") as f:
            boot_data = f.read()
        for idx in range(3):
            chunk = boot_data[idx * 128:(idx + 1) * 128]
            if chunk:
                write_sector(1 + idx, chunk)
    else:
        # Minimal boot sector placeholder
        boot_stub = bytearray(128)
        boot_stub[0] = 0x00
        boot_stub[1] = 0x01
        boot_stub[2:4] = struct.pack("<H", 0x0600)
        boot_stub[4:6] = struct.pack("<H", 0x0606)
        boot_stub[6] = 0x60
        write_sector(1, bytes(boot_stub))

    # Reserve sector 4 for catalog directory
    next_sec = 5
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
        scount = (len(data) + sector_size - 1) // sector_size
        if next_sec + scount - 1 > total_sectors:
            raise RuntimeError(
                f"Disk overflow writing {name}: need sector {next_sec + scount - 1} > {total_sectors}"
            )
        for i in range(scount):
            chunk = data[i * sector_size:(i + 1) * sector_size]
            write_sector(next_sec + i, chunk)
        # For entry 0 (ENGINE), store RUNAD in bytes 12..13 for bootloader.asm
        meta_len = engine_run if (idx_e == 0 and name8 == b"ENGINE  ") else len(data)
        entries.append((name8, next_sec, scount, meta_len))
        next_sec += scount

    # Write catalog directory to sector 4
    dir_buf = bytearray(b"WLK1")
    dir_buf.append(len(entries))
    dir_buf.extend(struct.pack("<HB", engine_load, 0))
    for name8, start_s, count_s, blen in entries:
        dir_buf.extend(struct.pack("<8sHHI", name8, start_s, count_s, blen))
    if len(dir_buf) > sector_size:
        raise RuntimeError(f"Directory overflows sector 4 ({len(dir_buf)} > {sector_size})")
    write_sector(4, bytes(dir_buf))

    header = make_atr_header(total_bytes, sector_size)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(header)
        f.write(img)

    used_kb = ((next_sec - 1) * sector_size) / 1024.0
    cap_kb = (total_bytes) / 1024.0
    print(f"Wrote {out_path} ({layout.upper()}): {len(entries)} entries, {used_kb:.1f} / {cap_kb:.1f} KB used ({next_sec - 1}/{total_sectors} sectors)")


def collect_assets(assets_root: str) -> list[tuple[str, bytes]]:
    blobs: list[tuple[str, bytes]] = []
    # Zones (8 panoramas)
    zdir = os.path.join(assets_root, "zones")
    for fname in sorted(os.listdir(zdir)):
        if fname.endswith(".bin"):
            tag = fname[:-4].upper()[:8]
            with open(os.path.join(zdir, fname), "rb") as f:
                blobs.append((tag, f.read()))
    # Concatenate sprites into one blob SPRITES
    sdir = os.path.join(assets_root, "sprites")
    sbuf = bytearray()
    for fname in sorted(os.listdir(sdir)):
        if fname.endswith(".bin"):
            with open(os.path.join(sdir, fname), "rb") as f:
                sbuf.extend(f.read())
    blobs.append(("SPRITES", bytes(sbuf)))
    # Concatenate bosses into one blob BOSSES
    bdir = os.path.join(assets_root, "bosses")
    bbuf = bytearray()
    for fname in sorted(os.listdir(bdir)):
        if fname.endswith(".bin"):
            with open(os.path.join(bdir, fname), "rb") as f:
                bbuf.extend(f.read())
    blobs.append(("BOSSES", bytes(bbuf)))
    # Compact Stage 1 Leg 1 & Leg 2 skyline strips (256x96 = 6144 B) for SIOV streaming
    for tag, fname in [("BERLINA", "berlin_a_strip.bin"), ("BERLINB", "berlin_b_strip.bin")]:
        fpath = os.path.join(assets_root, fname)
        if os.path.exists(fpath):
            with open(fpath, "rb") as f:
                blobs.append((tag, f.read()))
    return blobs


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser()
    ap.add_argument("--layout", choices=["ssdd", "dsdd"], default="dsdd")
    ap.add_argument("--xex", default=None)
    ap.add_argument("--bootloader", default=None)
    ap.add_argument("--assets", default=os.path.join(root, "assets_bin"))
    ap.add_argument("--out", default=os.path.join(root, "build", "walker_data.atr"))
    args = ap.parse_args()
    blobs = collect_assets(args.assets)
    build_atr(args.out, args.layout, args.xex, blobs, bootloader_path=args.bootloader)


if __name__ == "__main__":
    main()
