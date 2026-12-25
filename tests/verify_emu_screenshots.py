#!/usr/bin/env python3
"""Verify real atari800 emulator screenshots for BOTH walker.xex and walker.atr!

atari800 renders its 336x240 viewport centered inside the 640x480 window:
  viewport X = 152..488, Y = 120..360
Checks:
  1. Not stuck on Atari OS blue READY / BOOT ERROR screen or red bootloader error ($34).
  2. Upper skyline region (168..472, 148..255) has multi-shade Berlin ruins.
  3. Lower ground/Walker region (168..472, 260..308) has Walker + soldiers + ground line (no 4KB wrap!).
  4. HUD bar region (168..472, 310..352) has warm copper/brown/cream DLI pixels.
"""
import sys
from PIL import Image


def analyze(path: str):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    assert (w, h) in ((640, 480), (336, 240)), f"{path}: unexpected dimensions {w}x{h}"

    # Atari800's own screenshot is 336x240; scrot captures a 640x480 window.
    dx, dy = (-152, -120) if (w, h) == (336, 240) else (0, 0)
    def region(left, top, right, bottom):
        return im.crop((left + dx, top + dy, right + dx, bottom + dy))

    skyline = region(168, 148, 472, 255)
    ground_zone = region(168, 260, 472, 308)
    hud = region(168, 310, 472, 352)

    sky_px = list(skyline.getdata())
    gnd_px = list(ground_zone.getdata())
    hud_px = list(hud.getdata())

    # 1. Not Atari OS blue GR.0 screen
    blue_cnt = sum(1 for r, g, b in sky_px if b > r + 40 and b > g + 25)
    assert blue_cnt / len(sky_px) < 0.25, f"{path}: FAIL - Atari OS blue screen detected!"

    # 2. Not red bootloader error
    red_cnt = sum(1 for r, g, b in sky_px if r > g + 60 and r > b + 60)
    assert red_cnt / len(sky_px) < 0.25, f"{path}: FAIL - Red bootloader error screen detected!"

    # 3. Berlin skyline multi-shade diversity
    sky_bands = {(r + g + b) // (3 * 48) for r, g, b in sky_px}
    assert len(sky_bands) >= 3, f"{path}: FAIL - missing Berlin skyline grayscale bands ({sky_bands})!"

    # 4. Ground + Walker + Soldiers region must contain bright pixels AND dark road fill
    gnd_bright = sum(1 for r, g, b in gnd_px if (r + g + b) // 3 >= 140)
    gnd_mid = sum(1 for r, g, b in gnd_px if 40 <= (r + g + b) // 3 < 140)
    assert gnd_bright >= 150 and gnd_mid >= 500, (
        f"{path}: FAIL - ground/Walker zone missing expected sprites/road (bright={gnd_bright}, mid={gnd_mid})!"
    )

    # 5. Warm copper/cream HUD bar via DLI (real 24-line HUD = ~912 warm pixels in 336x240)
    warm_hud = sum(1 for r, g, b in hud_px if r > b + 20 and r > 40)
    assert warm_hud >= 700, f"{path}: FAIL - HUD missing warm copper/cream DLI pixels (warm_hud={warm_hud})!"

    uniq_total = len(set(im.getdata()))
    print(
        f"[PASS] real atari800 {path}: uniq_colors={uniq_total}, "
        f"gnd_bright={gnd_bright}, gnd_mid={gnd_mid}, warm_hud={warm_hud}"
    )


def main():
    paths = sys.argv[1:] or ["build/xex_screen.png", "build/atr_screen.png"]
    for p in paths:
        analyze(p)


if __name__ == "__main__":
    main()
