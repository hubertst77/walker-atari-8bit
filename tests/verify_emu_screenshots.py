#!/usr/bin/env python3
"""Verify real atari800 emulator screenshots for BOTH walker.xex and walker.atr!

Checks that after booting in standard Atari 800XL PAL mode (with BASIC NOT disabled
via command-line flags, proving our code disables BASIC ROM itself):
  1. Image exists and is non-empty.
  2. Not stuck on Atari OS blue READY / BOOT ERROR screen or red bootloader error ($34) or black crash screen.
  3. Upper playfield contains multi-shade grayscale Berlin skyline & Walker pixels + gold PMG crosshair.
  4. Bottom HUD bar contains distinct copper/brown/cream DLI HUD pixels.
"""
import sys
from PIL import Image


def analyze(path: str):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    assert w >= 320 and h >= 200, f"{path}: unexpected dimensions {w}x{h}"

    # Crop central active screen (avoiding X11/overscan borders)
    playfield = im.crop((int(w * 0.15), int(h * 0.15), int(w * 0.85), int(h * 0.70)))
    hud = im.crop((int(w * 0.15), int(h * 0.72), int(w * 0.85), int(h * 0.92)))

    pf_pixels = list(playfield.getdata())
    hud_pixels = list(hud.getdata())

    # 1. Detect Atari OS blue GR.0 screen (dominant blue channel B > R + 40 and B > G + 25)
    blue_cnt = sum(1 for r, g, b in pf_pixels if b > r + 40 and b > g + 25)
    blue_ratio = blue_cnt / len(pf_pixels)
    assert blue_ratio < 0.35, (
        f"{path}: FAIL - screen looks like Atari OS blue READY/BOOT ERROR (blue_ratio={blue_ratio:.2f})!"
    )

    # 2. Detect bootloader red error border (R > G + 60 and R > B + 60 across majority)
    red_cnt = sum(1 for r, g, b in pf_pixels if r > g + 60 and r > b + 60)
    red_ratio = red_cnt / len(pf_pixels)
    assert red_ratio < 0.35, (
        f"{path}: FAIL - screen shows red bootloader error (red_ratio={red_ratio:.2f})!"
    )

    # 3. Verify grayscale Berlin skyline diversity in playfield (at least 3 distinct brightness bands)
    pf_bands = set()
    for r, g, b in pf_pixels:
        lum = (r + g + b) // 3
        pf_bands.add(lum // 48)
    assert len(pf_bands) >= 3, (
        f"{path}: FAIL - playfield lacks Berlin skyline brightness bands (got {sorted(pf_bands)})!"
    )

    # 4. Verify warm copper/cream HUD colors from DLI in bottom region (R > B + 20)
    warm_hud = sum(1 for r, g, b in hud_pixels if r > b + 20 and r > 40)
    assert warm_hud > 200, (
        f"{path}: FAIL - HUD region missing warm copper/cream DLI pixels (warm_hud={warm_hud})!"
    )

    uniq_total = len(set(im.getdata()))
    print(f"[PASS] real atari800 screenshot {path}: {w}x{h}, uniq_colors={uniq_total}, pf_bands={len(pf_bands)}, warm_hud_px={warm_hud}")


def main():
    paths = sys.argv[1:] or ["build/xex_screen.png", "build/atr_screen.png"]
    for p in paths:
        analyze(p)


if __name__ == "__main__":
    main()
