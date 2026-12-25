#!/usr/bin/env python3
"""Compare rendered gun/body pixels against an independent bitmap model."""
from pathlib import Path
import re
import tempfile
from test_emu_renderer import INPUT_CALL, ROOT, change, initial_commands, run, view, VIEW_OFS


def sprite(name):
    text = (ROOT / 'src/generated/stage1_assets.inc').read_text()
    m = re.search(rf'\b{name}:\s*array[^=]*=\s*\((.*?)\);', text, re.S)
    assert m, name
    return bytes(int(v, 16) for v in re.findall(r'\$([0-9A-Fa-f]{2})', m[1]))


def half_towards_zero(value):
    return value // 2 if value >= 0 else -((-value) // 2)


def head_pose(ox, oy, tip_x, tip_y):
    """0 level, 1 and 2 raised by 18 and 36 degrees, 3 lowered by 18."""
    run, rise = abs(tip_x - ox), oy - tip_y
    if rise < 0:
        return 3 if -rise * 4 > run else 0
    return 2 if rise > run else 1 if rise * 4 > run else 0


def expected(wx, cx, cy):
    bg = view(VIEW_OFS[0])
    codes, ink, hole = sprite('SPR_WALKER'), sprite('WALKER_INK'), sprite('WALKER_HOLE')
    pixels = {}
    xb = wx // 4
    ox = (wx & 0xFC) + 9  # the gun is mounted on the byte-aligned cab
    dx, dy = cx - ox, cy - 99
    while abs(dx) > 20 or abs(dy) > 20:
        dx, dy = half_towards_zero(dx), half_towards_zero(dy)
    points, fx, fy = [], ox*16, 99*16
    for _ in range(8):
        fx, fy = fx + dx, fy + dy
        points.append((fx // 16, fy // 16))
    pose = head_pose(ox, 99, *points[-1])
    for y in range(81, 129):
        for col in range(xb - 1, min(xb + 7, 40)):
            value = bg[y][col]
            if xb <= col < xb + 6:
                # Four cabs of 24 rows, then the leg poses; 4 is the idle stance.
                part, row = (pose, y - 81) if y < 105 else (4, y - 105)
                i = part*144 + row*6 + col - xb
                value = (value & hole[codes[i]]) | ink[codes[i]]
            pixels[y, col] = value
    for x, y in points:
        pixels[y, x // 4] |= 0xC0 >> ((x % 4)*2)
    return pixels


def main():
    with tempfile.TemporaryDirectory(prefix='walker-gun-') as name:
        tmp = Path(name)
        for wx in (88, 124, 126, 136):
            for cx in (6, 52, 152):
                for cy in (12, 80, 124):
                    cmds = initial_commands() + [
                        change('GAMESTATE', [3]), change('OVERTIMER', [255]), change('WX', [wx]),
                        change('CX', [cx]), change('CY', [cy]),
                        change('FIRECOOL', [0]),
                        'c 1f90 00', 'c 1f68 ee 90 1f ad 90 1f c9 05 d0 01 ea 60',
                        f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f72', 'cont',
                        f'write 0800 1e87 {tmp}/lo.bin', f'write a000 b68f {tmp}/hi.bin']
                    output = run(cmds)
                    try:
                        buffers = [(tmp / 'hi.bin').read_bytes(), (tmp / 'lo.bin').read_bytes()]
                    except FileNotFoundError as e:
                        raise AssertionError(output[-2000:]) from e
                    for buf, data in enumerate(buffers):
                        for (y, col), value in expected(wx, cx, cy).items():
                            off = (y*40 if y < 102 else 0x1000 + (y-102)*40) if buf == 0 else (
                                y*40 if y < 51 else 0x800 + (y-51)*40)
                            actual = data[off + col]
                            assert actual == value, (f'buf={buf} wx={wx} cx={cx} cy={cy} '
                                                     f'y={y} xbyte={col}: ${actual:02X} != ${value:02X}')
        print('[PASS] Atari800: Walker gun and body match reference for 36 aim/position combinations')


if __name__ == '__main__':
    main()
