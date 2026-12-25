#!/usr/bin/env python3
"""Render seeded game states from Atari800 memory as unsmoothed PNG sheets.

Reads both 1bpp frame buffers, the PMG page and gun state from a running ATR.
This is a memory reconstruction (no GTIA colours), not an emulator screenshot.
Usage: tools/scene_shots.py OUTDIR [walk|death]
"""
from pathlib import Path
import re
import sys
import tempfile
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tests'))
from test_emu_renderer import INPUT_CALL, LISTING, change, initial_commands, run  # noqa: E402

TARGET = re.search(r'^[ \t]*\d+[ \t]+[0-9A-F]{4} 20 ([0-9A-F]{2}) ([0-9A-F]{2})[^\n]*jsr UPDATEINPUT',
                   LISTING, re.M)


def stepper():
    """Hook that stops every loop at $1F75 once $1F90 reaches the value in $1F91."""
    return ['c 1f90 00', 'c 1f68 ee 90 1f ad 90 1f cd 91 1f d0 01 ea 60',
            f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f73']


def decode(hi, lo, third, buf):
    img = Image.new('L', (320, 144))
    px = img.load()
    for y in range(144):
        if buf == 1:
            off, data = (y * 40 if y < 51 else 0x800 + (y - 51) * 40), lo
        else:
            off = y * 40 if y < 102 else (0x1000 if buf == 0 else 0x1800) + (y - 102) * 40
            data = hi if buf == 0 else third
        for x in range(320):
            if data[off + x // 8] & (0x80 >> (x & 7)):
                px[x, y] = 255
    return img


def overlay(img, pmg, regs):
    """Players 0/3 (scan line 28+y, HPOS 48+x) and missiles in colour."""
    img = img.convert('RGB')
    px = img.load()
    cx, cy, gx, gy, shots = regs
    def dot(cc, y, colour):
        for i in range(2):
            if 0 <= (cc * 2 + i) < 320 and 0 <= y < 144:
                px[cc * 2 + i, y] = colour
    for line in range(256):
        for bit in range(8):
            if pmg[0x400 + line] & (0x80 >> bit):
                dot(cx - 3 + bit, line - 32, (255, 210, 0))
            if pmg[0x700 + line] & (0x80 >> bit):
                dot(gx - 3 + bit, line - 32, (255, 90, 0))
    return img


def capture(setup, loops, buffers=(0, 1)):
    """Return overlay images after each requested loop count."""
    from test_emu_renderer import sym
    names = ['CX', 'CY']
    with tempfile.TemporaryDirectory() as t:
        cmds = initial_commands() + [change(k, v) for k, v in setup.items()] + stepper()
        for n in loops:
            cmds += [f'c 1f91 {n:02x}', 'cont',
                     f'write a000 b68f {t}/{n}h', f'write 0800 1e87 {t}/{n}l',
                     f'write c000 de8f {t}/{n}t', f'write 9800 9fff {t}/{n}p', f'write 9000 97ff {t}/{n}v']
        out = run(cmds)
        res = []
        for n in loops:
            try:
                hi, lo, third, pmg, var = (Path(f'{t}/{n}{c}').read_bytes() for c in 'hltpv')
            except FileNotFoundError as e:
                raise AssertionError(out[-1500:]) from e
            v = lambda name, i=0, var=var: var[sym(name) - 0x9000 + i]
            shown = (v('CURBUF') + 2) % 3  # the last finished buffer
            res.append((overlay(decode(hi, lo, third, shown), pmg,
                                (v('CX'), v('CY'), v('adr.GUNX', 7), v('adr.GUNY', 7), None)), v))
        return res


def sheet(images, crop, zoom, cols, labels, path):
    w, h = (crop[2] - crop[0]) * zoom, (crop[3] - crop[1]) * zoom
    rows = -(-len(images) // cols)
    out = Image.new('RGB', (cols * (w + 6), rows * (h + 18)), (40, 40, 60))
    d = ImageDraw.Draw(out)
    for i, (im, lab) in enumerate(zip(images, labels)):
        x, y = (i % cols) * (w + 6), (i // cols) * (h + 18)
        d.text((x + 2, y + 2), lab, fill=(255, 255, 0))
        out.paste(im.crop(crop).resize((w, h), Image.NEAREST), (x, y + 16))
    out.save(path)


def main():
    outdir = Path(sys.argv[1])
    outdir.mkdir(parents=True, exist_ok=True)
    which = sys.argv[2:] or ['walk', 'death']
    base = {'GAMESTATE': [0], 'WAVETIMER': [250], 'adr.BUFSCROLLX': [255, 255]}
    if 'walk' in which:
        for tag, start, d in (('left', 132, [255, 255]), ('right', 92, [1, 0])):
            r = capture({**base, 'WX': [start], 'WALKDIR': d, 'WALKERFRAME': [0]}, range(3, 12))
            xs = [v('WX') for _, v in r]
            # follow the walker so foot sliding is visible against the crop
            left = (min(xs) - 14) * 2
            sheet([im for im, _ in r], (left, 74, left + 130, 136), 4, 3,
                  [f'{tag} frame={v("WALKERFRAME") & 7} wx={v("WX")}' for _, v in r],
                  outdir / f'walk_{tag}.png')
    if 'death' in which:
        r = capture({**base, 'LIVES': [1], 'SHIELD': [20, 0], 'ZONELEG': [1], 'BOMBTIMER': [4],
                     'WX': [136]}, (3, 8, 14, 22, 30, 38, 46, 70))
        sheet([im for im, _ in r], (0, 0, 320, 144), 2, 2,
              [f'state={v("GAMESTATE")}' for _, v in r], outdir / 'death.png')


if __name__ == '__main__':
    main()
