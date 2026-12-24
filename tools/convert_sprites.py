#!/usr/bin/env python3
"""Convert Walker sprites (Walker, gun, enemies, effects) to Atari 2bpp + mask.

Color convention for Mode E sprites:
  0 = transparent (background shows through)
  1 = dark shade
  2 = mid shade
  3 = bright highlight
"""
import json
import os
from PIL import Image

SRC_ART = "/home/antigravity/walker_src/art"
OUT_DIR = "/home/antigravity/walker_atari/assets_bin/sprites"
PREVIEW_DIR = "/home/antigravity/walker_atari/build/previews/sprites"

# Native Mode E display dimensions derived from game.js drawArt() calls:
# PIXEL_X = 6, PIXEL_Y = 3
SPRITE_SPECS = [
    # Walker body (drawn 160x160 in 960x540 -> 27x53, pad width to 28 = 7 bytes)
    ("walker_idle", "walker-v3/idle.png", 28, 53),
    *[
        (f"walker_walk_{i}", f"walker-v3/walk/{i:02d}.png", 28, 53)
        for i in range(8)
    ],
    # Walker head (drawn 192 x (48*160/68) -> 32x38)
    *[
        (f"walker_head_{i}", f"walker-v3/head-{i}.png", 32, 38)
        for i in range(5)
    ],
    # Infantry (drawn 19x25 -> ~4x8, keep 8x10 for readability in Mode E!)
    *[
        (f"infantry_{i}", f"enemies/infantry/{i:02d}.png", 6, 10)
        for i in range(5)
    ],
    *[
        (f"death_{p}", f"enemies/death/{p}.png", 8, 10)
        for p in ["kneel", "fall", "down"]
    ],
    *[
        (f"corpse_{i}", f"enemies/corpses/{i:02d}.png", 8, 8)
        for i in range(3)
    ],
    # Paratrooper (drawn 23x35 -> 4x12, keep 8x16 crisp)
    *[
        (f"paratrooper_{i}", f"enemies/paratrooper/{i:02d}.png", 8, 16)
        for i in range(4)
    ],
    # Vehicles & structures
    ("tank", "enemies/tank/00.png", 16, 13),
    ("tank_wreck", "enemies/tank-wreck.png", 16, 13),
    ("truck", "enemies/truck/00.png", 12, 13),
    ("truck_wreck", "enemies/truck-wreck.png", 12, 8),
    ("tower", "enemies/tower-v2.png", 14, 38),
    ("tower_wreck", "enemies/tower-v2-wreck.png", 14, 38),
    ("mine_0", "enemies/mine-0.png", 8, 5),
    ("mine_1", "enemies/mine-1.png", 8, 5),
    ("supply", "enemies/supply.png", 8, 20),
    ("bomb", "enemies/bomb.png", 4, 8),
    ("heli_0", "enemies/helicopter-v2/00.png", 16, 16),
    ("heli_1", "enemies/helicopter-v2/01.png", 16, 16),
    ("heli_2", "enemies/helicopter-v2/02.png", 16, 16),
    ("heli_3", "enemies/helicopter-v2/03.png", 16, 16),
    ("heli_wreck", "enemies/helicopter-wreck.png", 16, 11),
    ("plane_0", "enemies/aircraft-v2/00.png", 20, 17),
    ("plane_1", "enemies/aircraft-v2/01.png", 20, 17),
    ("bomber_0", "enemies/bomber/00.png", 24, 19),
    ("bomber_1", "enemies/bomber/01.png", 24, 19),
    # Train cars (5 intact + 5 wreck)
    ("train_caboose", "enemies/train/caboose.png", 22, 17),
    ("train_flatbed", "enemies/train/flatbed.png", 24, 18),
    ("train_freight", "enemies/train/freight.png", 18, 17),
    ("train_tender", "enemies/train/tender.png", 16, 13),
    ("train_engine", "enemies/train/engine.png", 21, 17),
    ("train_caboose_w", "enemies/train/caboose-wreck.png", 22, 17),
    ("train_flatbed_w", "enemies/train/flatbed-wreck.png", 24, 18),
    ("train_freight_w", "enemies/train/freight-wreck.png", 18, 17),
    ("train_tender_w", "enemies/train/tender-wreck.png", 16, 13),
    ("train_engine_w", "enemies/train/engine-wreck.png", 21, 17),
    # Effects (downscaled & quantized to 3 colors + transparent)
    *[
        (f"explosion_{i}", f"effects/explosion/{i:02d}.png", 20, 20)
        for i in range(6)
    ],
    *[
        (f"muzzle_{i}", f"effects/muzzle/{i:02d}.png", 8, 8)
        for i in range(3)
    ],
    *[
        (f"blood_{i}", f"enemies/blood/{i:02d}.png", 8, 6)
        for i in range(3)
    ],
]


def lum(rgb):
    return 0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2]


def quantize_sprite_3c(im_rgba: Image.Image):
    """Convert RGBA image to 2-bit index array (0=transparent, 1..3=dark..bright)."""
    w, h = im_rgba.size
    pixels = list(im_rgba.getdata())
    opaque_lums = sorted({round(lum(p), 1) for p in pixels if p[3] >= 96})

    if len(opaque_lums) == 0:
        return [0] * (w * h), []
    elif len(opaque_lums) <= 3:
        # Direct sorted ramp mapping
        uniq_rgb = sorted({p[:3] for p in pixels if p[3] >= 96}, key=lum)
        cmap = {c: idx + 1 for idx, c in enumerate(uniq_rgb)}
        out = [0 if p[3] < 96 else cmap[p[:3]] for p in pixels]
        return out, uniq_rgb
    else:
        # Bucket by luminance quantiles (1=dark, 2=mid, 3=bright)
        lo = opaque_lums[0]
        hi = opaque_lums[-1]
        span = max(1.0, hi - lo)
        out = []
        for p in pixels:
            if p[3] < 96:
                out.append(0)
            else:
                v = (lum(p) - lo) / span
                if v < 0.33:
                    out.append(1)
                elif v < 0.67:
                    out.append(2)
                else:
                    out.append(3)
        return out, [(0, 0, 0), (128, 128, 128), (255, 255, 255)]


def pack_sprite_2bpp_and_mask(indices, w, h):
    """Pad width to multiple of 4 pixels (1 byte), return (data_bytes, mask_bytes, width_bytes).

    mask bit pair is 11 for transparent (AND with screen), 00 for opaque (then OR with data).
    """
    wb = (w + 3) // 4
    data = bytearray(wb * h)
    mask = bytearray(wb * h)
    for y in range(h):
        for bx in range(wb):
            d = 0
            m = 0
            for k in range(4):
                x = bx * 4 + k
                val = indices[y * w + x] if x < w else 0
                shift = (3 - k) * 2
                if val == 0:
                    m |= (3 << shift)  # keep background
                else:
                    d |= (val << shift)
            data[y * wb + bx] = d
            mask[y * wb + bx] = m
    return bytes(data), bytes(mask), wb


def save_preview(indices, w, h, path):
    pal = [(0, 0, 0, 0), (50, 75, 110, 255), (120, 165, 210, 255), (220, 240, 255, 255)]
    im = Image.new("RGBA", (w, h))
    im.putdata([pal[i] for i in indices])
    im.save(path)


def convert_gun_sheet():
    """Convert walker-gun.png (8x4 grid of 52x52 cells, 32 directions).
    Crop each cell to its tight bounding box to save huge amounts of RAM!
    """
    path = os.path.join(SRC_ART, "walker-gun.png")
    sheet = Image.open(path).convert("RGBA")
    cell = 52
    total_data = 0
    gun_meta = []
    # Draw size in game.js: GUN_SIZE=130 -> 130/6 = 21.7 px x 130/3 = 43.3 px
    # Native 52x52 cell scaled to 22x44 matches Mode E aspect ratio!
    for d in range(32):
        cx = (d % 8) * cell
        cy = (d // 8) * cell
        frame = sheet.crop((cx, cy, cx + cell, cy + cell)).resize((22, 44), Image.NEAREST)
        idx, _ = quantize_sprite_3c(frame)
        # Tight bbox
        xs = [x for y in range(44) for x in range(22) if idx[y * 22 + x] != 0]
        ys = [y for y in range(44) for x in range(22) if idx[y * 22 + x] != 0]
        if xs:
            x0, x1 = min(xs), max(xs) + 1
            y0, y1 = min(ys), max(ys) + 1
        else:
            x0, x1, y0, y1 = 0, 4, 0, 4
        crop_w, crop_h = x1 - x0, y1 - y0
        crop_idx = [idx[y * 22 + x] for y in range(y0, y1) for x in range(x0, x1)]
        data, mask, wb = pack_sprite_2bpp_and_mask(crop_idx, crop_w, crop_h)
        with open(os.path.join(OUT_DIR, f"gun_{d:02d}.bin"), "wb") as f:
            f.write(data + mask)
        total_data += len(data) + len(mask)
        gun_meta.append({
            "dir": d, "ox": x0, "oy": y0, "w_bytes": wb, "h": crop_h,
            "data_bytes": len(data), "total_bytes": len(data) + len(mask)
        })
    return gun_meta, total_data


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(PREVIEW_DIR, exist_ok=True)

    manifest = {"sprites": [], "gun": []}
    total_dm = 0

    for name, rel, tw, th in SPRITE_SPECS:
        path = os.path.join(SRC_ART, rel)
        im = Image.open(path).convert("RGBA").resize((tw, th), Image.NEAREST)
        idx, _ = quantize_sprite_3c(im)
        data, mask, wb = pack_sprite_2bpp_and_mask(idx, tw, th)
        with open(os.path.join(OUT_DIR, f"{name}.bin"), "wb") as f:
            f.write(data + mask)
        save_preview(idx, tw, th, os.path.join(PREVIEW_DIR, f"{name}.png"))
        total_dm += len(data) + len(mask)
        manifest["sprites"].append({
            "name": name, "src": rel, "w_px": tw, "w_bytes": wb, "h": th,
            "data_bytes": len(data), "total_bytes": len(data) + len(mask)
        })

    gun_meta, gun_total = convert_gun_sheet()
    manifest["gun"] = gun_meta

    print(f"Converted {len(SPRITE_SPECS)} sprites: {total_dm} B (data+mask, raw)")
    print(f"Converted 32 cropped gun frames: {gun_total} B (data+mask, raw)")
    print(f"GRAND TOTAL sprites+gun (data+mask): {(total_dm + gun_total)/1024:.2f} KB")
    print(f"  (data only, half): {(total_dm + gun_total)/2048:.2f} KB")
    with open(os.path.join(OUT_DIR, "sprites_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)


if __name__ == "__main__":
    main()
