#!/usr/bin/env python3
"""Crop, downscale, and quantize zone-bosses.png (1881x836 RGBA) to Atari 2bpp+mask."""
import json
import os
from PIL import Image

SRC_FILE = "/home/antigravity/walker_src/art/enemies/zone-bosses.png"
OUT_DIR = "/home/antigravity/walker_atari/assets_bin/bosses"
PREVIEW_DIR = "/home/antigravity/walker_atari/build/previews/bosses"

# Exact specs copied from ZONE_BOSSES in game.js
BOSS_SPECS = [
    {
        "name": "siege_dozer",
        "width": 250, "height": 123,
        "frame": {"x": 0, "y": 0, "width": 627, "height": 310,
                  "crop": {"x": 80, "y": 58, "width": 491, "height": 223},
                  "damagedCrop": {"x": 60, "y": 41, "width": 486, "height": 240}},
    },
    {
        "name": "rocket_carrier",
        "width": 276, "height": 160,
        "frame": {"x": 0, "y": 310, "width": 627, "height": 310,
                  "crop": {"x": 97, "y": 34, "width": 423, "height": 212},
                  "damagedCrop": {"x": 90, "y": 37, "width": 437, "height": 209}},
    },
    {
        "name": "assault_ship",
        "width": 322, "height": 172,
        "frame": {"x": 0, "y": 620, "width": 627, "height": 216,
                  "crop": {"x": 73, "y": 10, "width": 463, "height": 177},
                  "damagedCrop": {"x": 52, "y": 0, "width": 487, "height": 187}},
    },
]

PIXEL_X = 6.0
PIXEL_Y = 3.0


def lum(p):
    return 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]


def quantize_3c(im_rgba):
    pixels = list(im_rgba.getdata())
    opaque = [lum(p) for p in pixels if p[3] >= 96]
    if not opaque:
        return [0] * len(pixels)
    lo, hi = min(opaque), max(opaque)
    span = max(1.0, hi - lo)
    out = []
    for p in pixels:
        if p[3] < 96:
            out.append(0)
        else:
            v = (lum(p) - lo) / span
            out.append(1 if v < 0.34 else (2 if v < 0.67 else 3))
    return out


def pack_2bpp_mask(idx, w, h):
    wb = (w + 3) // 4
    data = bytearray(wb * h)
    mask = bytearray(wb * h)
    for y in range(h):
        for bx in range(wb):
            d = m = 0
            for k in range(4):
                x = bx * 4 + k
                val = idx[y * w + x] if x < w else 0
                sh = (3 - k) * 2
                if val == 0:
                    m |= (3 << sh)
                else:
                    d |= (val << sh)
            data[y * wb + bx] = d
            mask[y * wb + bx] = m
    return bytes(data), bytes(mask), wb


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    sheet = Image.open(SRC_FILE).convert("RGBA")
    manifest = []
    total = 0

    for spec in BOSS_SPECS:
        fr = spec["frame"]
        for state, x_off, crop_key in [("intact", 0, "crop"), ("damaged", 1254, "damagedCrop")]:
            c = fr[crop_key]
            box = (fr["x"] + x_off + c["x"], fr["y"] + c["y"],
                   fr["x"] + x_off + c["x"] + c["width"], fr["y"] + c["y"] + c["height"])
            w_mode_e = max(4, round((spec["width"] * c["width"] / fr["width"]) / PIXEL_X))
            h_mode_e = max(4, round((spec["height"] * c["height"] / fr["height"]) / PIXEL_Y))
            cropped = sheet.crop(box).resize((w_mode_e, h_mode_e), Image.BILINEAR)
            idx = quantize_3c(cropped)
            data, mask, wb = pack_2bpp_mask(idx, w_mode_e, h_mode_e)
            fname = f"{spec['name']}_{state}"
            with open(os.path.join(OUT_DIR, f"{fname}.bin"), "wb") as f:
                f.write(data + mask)
            # Preview
            pal = [(0, 0, 0, 0), (60, 45, 70, 255), (150, 120, 170, 255), (235, 225, 245, 255)]
            prev = Image.new("RGBA", (w_mode_e, h_mode_e))
            prev.putdata([pal[i] for i in idx])
            prev.save(os.path.join(PREVIEW_DIR, f"{fname}.png"))
            sz = len(data) + len(mask)
            total += sz
            print(f"  {fname:26s} {w_mode_e:2d}x{h_mode_e:<2d} ({wb:2d}B/row) -> {len(data):4d}B data + {len(mask):4d}B mask = {sz:4d}B")
            manifest.append({"name": fname, "w_px": w_mode_e, "w_bytes": wb, "h": h_mode_e,
                             "data_bytes": len(data), "total_bytes": sz})

    print(f"TOTAL bosses (3 intact + 3 damaged, data+mask): {total} B ({total/1024:.2f} KB)")
    with open(os.path.join(OUT_DIR, "bosses_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)


if __name__ == "__main__":
    main()
