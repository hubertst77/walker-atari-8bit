#!/usr/bin/env python3
"""Automated tests validating all converted 2bpp zone, sprite, and boss assets."""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets_bin")


def test_zones():
    manifest_path = os.path.join(ASSETS, "zones", "zones_manifest.json")
    assert os.path.exists(manifest_path), "Missing zones_manifest.json"
    with open(manifest_path) as f:
        zones = json.load(f)
    assert len(zones) == 8, f"Expected 8 zone sections, got {len(zones)}"
    for z in zones:
        bin_path = os.path.join(ASSETS, "zones", f"{z['name']}.bin")
        assert os.path.exists(bin_path), f"Missing {bin_path}"
        sz = os.path.getsize(bin_path)
        expected = z["width_bytes"] * z["height"]
        assert sz == expected, f"{z['name']}: size {sz} != expected {expected}"
        assert z["height"] == 144, f"{z['name']}: height {z['height']} != 144"
        assert len(z["palette"]) == 4, f"{z['name']}: palette count != 4"
    print(f"[PASS] zones: {len(zones)} sections validated")


def test_sprites():
    manifest_path = os.path.join(ASSETS, "sprites", "sprites_manifest.json")
    assert os.path.exists(manifest_path), "Missing sprites_manifest.json"
    with open(manifest_path) as f:
        m = json.load(f)
    assert len(m["sprites"]) >= 70, f"Expected >= 70 sprites, got {len(m['sprites'])}"
    assert len(m["gun"]) == 32, f"Expected 32 gun directions, got {len(m['gun'])}"
    total = 0
    for s in m["sprites"]:
        p = os.path.join(ASSETS, "sprites", f"{s['name']}.bin")
        assert os.path.exists(p), f"Missing {p}"
        sz = os.path.getsize(p)
        assert sz == s["total_bytes"], f"{s['name']}: {sz} != {s['total_bytes']}"
        assert sz == s["data_bytes"] * 2, f"{s['name']}: data+mask mismatch"
        total += sz
    for g in m["gun"]:
        p = os.path.join(ASSETS, "sprites", f"gun_{g['dir']:02d}.bin")
        assert os.path.exists(p), f"Missing {p}"
        sz = os.path.getsize(p)
        assert sz == g["total_bytes"], f"gun_{g['dir']:02d}: {sz} != {g['total_bytes']}"
        total += sz
    assert total < 24 * 1024, f"Sprite budget exceeded: {total} B >= 24 KB"
    print(f"[PASS] sprites+gun: {len(m['sprites'])} sprites + 32 gun frames ({total} B)")


def test_bosses():
    manifest_path = os.path.join(ASSETS, "bosses", "bosses_manifest.json")
    assert os.path.exists(manifest_path), "Missing bosses_manifest.json"
    with open(manifest_path) as f:
        bosses = json.load(f)
    assert len(bosses) == 6, f"Expected 6 boss frames (3x2), got {len(bosses)}"
    total = 0
    for b in bosses:
        p = os.path.join(ASSETS, "bosses", f"{b['name']}.bin")
        assert os.path.exists(p), f"Missing {p}"
        sz = os.path.getsize(p)
        assert sz == b["total_bytes"], f"{b['name']}: {sz} != {b['total_bytes']}"
        total += sz
    assert total < 8 * 1024, f"Boss budget exceeded: {total} B >= 8 KB"
    print(f"[PASS] bosses: {len(bosses)} frames validated ({total} B)")


def test_stage1_masked_sprites():
    # BlitMasked skips fully transparent bytes; those bytes must contain no ink.
    text = open(os.path.join(ROOT, "src", "generated", "stage1_assets.inc")).read()
    arrays = {
        m.group(1): bytes(int(value, 16) for value in re.findall(r"\$([0-9A-Fa-f]{2})", m.group(2)))
        for m in re.finditer(r"\b(SPR_\w+_[DM]):\s*array[^=]*=\s*\((.*?)\);", text, re.S)
    }
    masks = [name for name in arrays if name.endswith("_M")]
    assert masks, "No Stage 1 masked sprites found"
    for name in masks:
        data = arrays["SPR_EXPA_D" if name == "SPR_EXP_M" else name[:-1] + "D"]
        mask = arrays[name]
        assert len(data) == len(mask), f"{name}: mask/data lengths differ"
        assert all(not (d & m) for d, m in zip(data, mask)), f"{name}: ink under transparent mask"
    print(f"[PASS] stage1 masks: {len(masks)} sprite pairs preserve transparent pixels")


def main():
    test_zones()
    test_sprites()
    test_bosses()
    test_stage1_masked_sprites()


if __name__ == "__main__":
    main()
