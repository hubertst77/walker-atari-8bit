#!/usr/bin/env python3
"""Convert Walker zone panoramas to Atari 8-bit ANTIC Mode E (2bpp) format.

Also computes simple 8x8 tile deduplication and RLE stats so we can verify
the exact RAM and ATR disk footprint for all 8 sections.
"""
import json
import os
from PIL import Image

SRC_ART = "/home/antigravity/walker_src/art"
OUT_DIR = "/home/antigravity/walker_atari/assets_bin/zones"
PREVIEW_DIR = "/home/antigravity/walker_atari/build/previews/zones"

PLAYFIELD_H = 144
GY = 430.0
ROUTE_HEIGHT = GY * 269.0 / 248.0  # matches game.js
PIXEL_Y = 3.0
ROUTE_MODE_E_H = ROUTE_HEIGHT / PIXEL_Y  # ~155.47 Mode E rows
CROP_SRC_H = int(round(192.0 * (PLAYFIELD_H / ROUTE_MODE_E_H)))  # ~178 rows

ZONES = [
    ("berlin_a", "berlin-route-mono.png", 168),   # 1012/6 ~ 169 Mode E px
    ("berlin_b", "berlin-route2-mono.png", 140),  # 840/6 = 140 Mode E px
    ("la_a",     "zones/la-a.png",         168),
    ("la_b",     "zones/la-b.png",         168),
    ("me_a",     "zones/me-a.png",         168),
    ("me_b",     "zones/me-b.png",         168),
    ("war_a",    "zones/war-a.png",        168),
    ("war_b",    "zones/war-b.png",        168),
]


def lum(rgb):
    r, g, b = rgb[:3]
    return 0.299 * r + 0.587 * g + 0.114 * b


def pack_2bpp(indices, width, height):
    """Pack row-major 2-bit pixel indices (4 pixels per byte, MSB first)."""
    assert width % 4 == 0
    bpr = width // 4
    out = bytearray(bpr * height)
    for y in range(height):
        row_off = y * bpr
        base = y * width
        for bx in range(bpr):
            i = base + bx * 4
            out[row_off + bx] = (
                ((indices[i] & 3) << 6)
                | ((indices[i + 1] & 3) << 4)
                | ((indices[i + 2] & 3) << 2)
                | (indices[i + 3] & 3)
            )
    return bytes(out)


def pack_rle(data: bytes) -> bytes:
    """Simple PackBits-style RLE:
    - control byte n in 0..127: copy next (n+1) literal bytes
    - control byte n in 128..255: repeat next byte (257-n) times
    """
    out = bytearray()
    i = 0
    n = len(data)
    while i < n:
        # Check run
        run_val = data[i]
        run_len = 1
        while i + run_len < n and run_len < 128 and data[i + run_len] == run_val:
            run_len += 1
        if run_len >= 3:
            out.append(257 - run_len)
            out.append(run_val)
            i += run_len
        else:
            lit_start = i
            lit_len = 0
            while i < n and lit_len < 128:
                # stop if a run of 3+ begins
                if i + 2 < n and data[i] == data[i + 1] == data[i + 2]:
                    break
                i += 1
                lit_len += 1
            out.append(lit_len - 1)
            out.extend(data[lit_start:lit_start + lit_len])
    return bytes(out)


def tile_dedup(raw_2bpp, width_bytes, height, tile_h=8, tile_w_bytes=2):
    """Deduplicate 8px-wide x 8px-tall (2 bytes x 8 rows) blocks."""
    assert height % tile_h == 0
    assert width_bytes % tile_w_bytes == 0
    cols = width_bytes // tile_w_bytes
    rows = height // tile_h
    tiles = {}
    tile_list = []
    tilemap = bytearray()
    for tr in range(rows):
        for tc in range(cols):
            blk = bytearray()
            for dy in range(tile_h):
                off = (tr * tile_h + dy) * width_bytes + tc * tile_w_bytes
                blk.extend(raw_2bpp[off:off + tile_w_bytes])
            key = bytes(blk)
            if key not in tiles:
                tiles[key] = len(tile_list)
                tile_list.append(key)
            tilemap.append(tiles[key] & 0xFF)
    return tile_list, bytes(tilemap), cols, rows


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(PREVIEW_DIR, exist_ok=True)

    # Note: Keep full source horizontal detail at 250-byte width (1000 px wide!)
    # because the camera scrolls across ~1000 px of panorama.
    summary = []
    total_raw = 0
    total_rle = 0
    total_tiled = 0

    print(f"Converting {len(ZONES)} zone panoramas (crop src H={CROP_SRC_H} -> {PLAYFIELD_H} Mode E rows)...")
    print(f"{'Name':10s} {'Src':10s} {'Raw 2bpp':>10s} {'RLE':>10s} {'Tiles':>7s} {'Tile+Map':>10s} {'T+M RLE':>10s}")
    print("-" * 76)

    for name, rel, _ in ZONES:
        path = os.path.join(SRC_ART, rel)
        im = Image.open(path).convert("RGB")
        # Crop top CROP_SRC_H rows (aligns bottom edge to ground GY)
        cropped = im.crop((0, 0, im.width, min(CROP_SRC_H, im.height)))
        # Ensure width is multiple of 4 pixels (1 byte in Mode E)
        target_w = (cropped.width // 4) * 4
        resized = cropped.resize((target_w, PLAYFIELD_H), Image.NEAREST)

        # Extract 4 colors sorted by luminance
        uniq = sorted({px for px in resized.getdata()}, key=lum)
        if len(uniq) > 4:
            # Quantize defensively if needed
            q = resized.quantize(colors=4, method=Image.MEDIANCUT).convert("RGB")
            resized = q
            uniq = sorted({px for px in resized.getdata()}, key=lum)
        cmap = {c: i for i, c in enumerate(uniq)}
        indices = [cmap[px] for px in resized.getdata()]

        raw = pack_2bpp(indices, target_w, PLAYFIELD_H)
        rle = pack_rle(raw)

        # Tile stats (8x8 Mode E px = 2 bytes x 8 rows)
        wb = target_w // 4
        # Pad width_bytes to even for 2-byte tiles if needed
        if wb % 2 == 1:
            padded = bytearray()
            for y in range(PLAYFIELD_H):
                padded.extend(raw[y * wb:(y + 1) * wb])
                padded.append(0)
            t_raw = bytes(padded)
            t_wb = wb + 1
        else:
            t_raw = raw
            t_wb = wb
        tiles, tmap, cols, rows = tile_dedup(t_raw, t_wb, PLAYFIELD_H, tile_h=8, tile_w_bytes=2)
        tile_data_size = len(tiles) * 16 + len(tmap)
        tm_blob = b"".join(tiles) + tmap
        tm_rle = pack_rle(tm_blob)

        with open(os.path.join(OUT_DIR, f"{name}.bin"), "wb") as f:
            f.write(raw)
        with open(os.path.join(OUT_DIR, f"{name}.rle"), "wb") as f:
            f.write(rle)
        resized.save(os.path.join(PREVIEW_DIR, f"{name}.png"))

        total_raw += len(raw)
        total_rle += len(rle)
        total_tiled += len(tm_rle)

        print(f"{name:10s} {im.width}x{im.height:<5d} {len(raw):9d}B {len(rle):9d}B {len(tiles):7d} {tile_data_size:9d}B {len(tm_rle):9d}B")
        summary.append({
            "name": name,
            "src": rel,
            "width_px": target_w,
            "width_bytes": wb,
            "height": PLAYFIELD_H,
            "palette": [f"#{r:02x}{g:02x}{b:02x}" for r, g, b in uniq],
            "raw_bytes": len(raw),
            "rle_bytes": len(rle),
            "unique_8x8_tiles": len(tiles),
            "tile_plus_map_bytes": tile_data_size,
            "tile_plus_map_rle_bytes": len(tm_rle),
        })

    print("-" * 76)
    print(f"{'TOTAL':10s} {'':10s} {total_raw:9d}B {total_rle:9d}B {'':7s} {'':10s} {total_tiled:9d}B")
    print(f"TOTAL MB/KB: raw={total_raw/1024:.1f} KB, rle={total_rle/1024:.1f} KB, tiled+rle={total_tiled/1024:.1f} KB")

    with open(os.path.join(OUT_DIR, "zones_manifest.json"), "w") as f:
        json.dump(summary, f, indent=2)


if __name__ == "__main__":
    main()
