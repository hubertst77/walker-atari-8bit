#!/usr/bin/env python3
"""While walking, the barrel must stay on the drawn cab (byte column and drop)."""
import re
from test_emu_renderer import INPUT_CALL, change, initial_commands, read_byte, run, sym


def tip(cab, drop, cx, cy):
    ox, oy = cab + 9, 99 + drop
    dx, dy = cx - ox, cy - oy
    half = lambda v: v // 2 if v >= 0 else -((-v) // 2)
    while abs(dx) > 20 or abs(dy) > 20:
        dx, dy = half(dx), half(dy)
    return ox + (8 * dx) // 16, oy + (8 * dy) // 16


def main():
    count = 0
    for start, direction in ((132, [255, 255]), (92, [1, 0])):  # game parity of wx/frame
        for cx, cy in ((52, 120), (20, 60)):
            for loops in range(1, 9):
                cmds = initial_commands() + [
                    change('GAMESTATE', [0]), change('WAVETIMER', [250]), change('WX', [start]),
                    change('WALKDIR', direction), change('WALKERFRAME', [0]),
                    change('CX', [cx]), change('CY', [cy]),
                    'c 1f90 00', f'c 1f68 ee 90 1f ad 90 1f c9 {loops + 1:02x} d0 01 ea 60',
                    f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f72', 'cont',
                    f'm {sym("WX"):04x} l1', f'm {sym("WALKERFRAME"):04x} l1',
                    f'm {sym("adr.GUNX") + 7:04x} l1', f'm {sym("adr.GUNY") + 7:04x} l1']
                out = run(cmds)
                wx, frame = read_byte(out, sym('WX')), read_byte(out, sym('WALKERFRAME'))
                got = (read_byte(out, sym('adr.GUNX') + 7), read_byte(out, sym('adr.GUNY') + 7))
                assert wx != start, 'walker did not move'
                want = tip(wx & 0xFC, (frame & 2) >> 1, cx, cy)
                assert got == want, f'wx={wx} frame={frame & 7}: muzzle {got}, cab mount {want}'
                count += 1
    print(f'[PASS] Atari800 walking gun: muzzle fixed to the cab in {count} steps')


if __name__ == '__main__':
    main()
