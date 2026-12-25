#!/usr/bin/env python3
"""Walker pose at the walking limit: Z/X held against the edge must not freeze a stride.

Runs four real game loops in ST_PLAY (input call replaced by a loop counter, so
WALKDIR set here stays held). Compares the walker's screen area in both frame
buffers for held Z/X against idle. Reads WX to prove the walker really moved in
the open and really stood still at the limit.
"""
import tempfile
from pathlib import Path
from test_emu_renderer import INPUT_CALL, change, initial_commands, read_byte, run, sym


def frame(tmp, tag, wx, walk_dir, walker_frame):
    cmds = initial_commands()
    cmds += [change('GAMESTATE', [0]), change('SCROLLX', [0]), change('WAVETIMER', [200]),
             change('adr.BUFSCROLLX', [255, 255]),
             change('WX', [wx]), change('WALKDIR', list(walk_dir.to_bytes(2, 'little', signed=True))),
             change('WALKERFRAME', [walker_frame]),
             'c 1f90 00', 'c 1f68 ee 90 1f ad 90 1f c9 05 d0 01 ea 60',
             f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f72', 'cont',
             f'm {sym("WX"):04x} l1',
             f'write 0800 1e87 {tmp}/{tag}_lo.bin', f'write a000 b68f {tmp}/{tag}_hi.bin']
    out = run(cmds)
    lo = (tmp / f'{tag}_lo.bin').read_bytes()
    hi = (tmp / f'{tag}_hi.bin').read_bytes()
    first = max(wx // 4 - 1, 0)
    area = []
    for buf, data in enumerate((hi, lo)):
        for y in range(70, 132):
            if buf == 0:
                off = y * 40 if y < 102 else 0x1000 + (y - 102) * 40
            else:
                off = y * 40 if y < 51 else 0x800 + (y - 51) * 40
            area.append(data[off + first:off + first + 9])
    return read_byte(out, sym('WX')), b''.join(area)


def main():
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        for name, wx, direction in (('left', 88, -1), ('right', 136, 1)):
            for wf in (1, 2, 3, 5):  # stride phases incl. cab-lowered and leg-extended
                end_held, held = frame(tmp, f'{name}{wf}h', wx, direction, wf)
                end_idle, idle = frame(tmp, f'{name}{wf}i', wx, 0, wf)
                assert end_held == wx and end_idle == wx, f'{name}: walker moved at its limit ({end_held})'
                assert held == idle, f'{name} limit, phase {wf}: held key draws a frozen stride, not the idle pose'
        end_held, held = frame(tmp, 'mh', 112, -1, 1)
        assert end_held == 104, f'walker did not walk 4 loops in the open (WX={end_held})'
        end_idle, idle = frame(tmp, 'mi', 112, 0, 1)
        assert end_idle == 112 and held != idle, 'walking in the open must still draw a moving walker'
        print('[PASS] Atari800 walk limit: idle pose at both limits, walker walks in the open')


if __name__ == '__main__':
    main()
