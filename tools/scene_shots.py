#!/usr/bin/env python3
"""Rebuild seeded scenes from Atari800 memory as unsmoothed colour PNG sheets.

Frame buffers, the walker players and the street palette are combined like ANTIC E and
GTIA would. Crosshair, enemy shots and HUD are left out. Not an emulator screenshot.
Usage: tools/scene_shots.py OUTDIR [walk|death]
"""
from pathlib import Path
import sys
import tempfile
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tests'))
from test_emu_renderer import INPUT_CALL, change, initial_commands, run, sym  # noqa: E402

GREY = [(0, 0, 0), (57, 57, 57), (101, 101, 101), (200, 200, 200)]
STREET = [(0, 0, 0), (57, 57, 57), (123, 123, 123), (97, 170, 70)]   # PAL $00 $04 $0A $BA
BODY = (41, 86, 143)                                                  # PAL $86


def capture(setup, loops):
    """Return (image, state) after each loop count; walking keeps the seeded WALKDIR."""
    names = ('CURBUF', 'PCAB', 'WX', 'WALKERFRAME', 'GAMESTATE')
    at = {n: sym(n) - 0x8000 for n in names}
    result = []
    with tempfile.TemporaryDirectory() as t:
        cmds = initial_commands() + [change(k, v) for k, v in setup.items()]
        cmds += ['c 1f90 00', 'c 1f68 ee 90 1f ad 90 1f cd 91 1f d0 01 ea 60',
                 f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f73']
        for n in loops:
            cmds += [f'c 1f91 {n:02x}', 'cont', f'write a000 b68f {t}/{n}a', f'write 0800 1e87 {t}/{n}b',
                     f'write c000 de8f {t}/{n}c', f'write 9d00 9fff {t}/{n}p', f'write 8000 97ff {t}/{n}v']
        out = run(cmds)
        for n in loops:
            assert Path(f'{t}/{n}v').exists(), out[-1500:]
            part = {c: Path(f'{t}/{n}{c}').read_bytes() for c in 'abcpv'}
            state = {k: part['v'][a] for k, a in at.items()}
            buf = (state['CURBUF'] + 2) % 3
            data, split, second = ((part['a'], 102, 0x1000), (part['b'], 51, 0x800), (part['c'], 102, 0x1800))[buf]
            image = Image.new('RGB', (160, 144))
            px = image.load()
            for y in range(144):
                row = y * 40 if y < split else second + (y - split) * 40
                pal = STREET if y >= 115 else GREY
                for x in range(160):
                    px[x, y] = pal[data[row + x // 4] >> (6 - 2 * (x & 3)) & 3]
                    cx = x - state['PCAB']
                    if 0 <= cx < 24 and part['p'][256 * (cx // 8) + y + 32] & (128 >> (cx & 7)):
                        px[x, y] = BODY
            result.append((image, state))
    return result


def sheet(images, crop, zoom, cols, labels, path):
    w, h = (crop[2] - crop[0]) * zoom * 2, (crop[3] - crop[1]) * zoom
    out = Image.new('RGB', (cols * (w + 6), -(-len(images) // cols) * (h + 18)), (40, 40, 60))
    d = ImageDraw.Draw(out)
    for i, (im, label) in enumerate(zip(images, labels)):
        x, y = (i % cols) * (w + 6), (i // cols) * (h + 18)
        d.text((x + 2, y + 2), label, fill=(255, 255, 0))
        out.paste(im.crop(crop).resize((w, h), Image.NEAREST), (x, y + 16))
    out.save(path)


def main():
    outdir = Path(sys.argv[1])
    outdir.mkdir(parents=True, exist_ok=True)
    which = sys.argv[2:] or ['walk', 'death']
    base = {'GAMESTATE': [0], 'WAVETIMER': [250]}
    if 'walk' in which:
        for tag, start, d in (('left', 132, [255, 255]), ('right', 92, [1, 0])):
            r = capture({**base, 'WX': [start], 'WALKDIR': d, 'WALKERFRAME': [0]}, range(3, 12))
            left = min(s['WX'] for _, s in r) - 10
            sheet([im for im, _ in r], (left, 78, left + 58, 134), 4, 3,
                  [f'{tag} phase={s["WALKERFRAME"] & 7} wx={s["WX"]}' for _, s in r], outdir / f'walk_{tag}.png')
    if 'death' in which:
        r = capture({**base, 'LIVES': [1], 'SHIELD': [20, 0], 'BOMBTIMER': [4], 'WX': [136]},
                    (3, 8, 14, 22, 30, 38, 46, 70))
        sheet([im for im, _ in r], (0, 0, 160, 144), 2, 2, [f'state={s["GAMESTATE"]}' for _, s in r],
              outdir / 'death.png')


if __name__ == '__main__':
    main()
