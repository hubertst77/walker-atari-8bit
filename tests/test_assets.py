#!/usr/bin/env python3
"""Automated tests validating all converted 2bpp zone, sprite, and boss assets."""
import json
import os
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


def main():
    test_zones()
    test_sprites()
    test_bosses()


if __name__ == "__main__":
    main()
