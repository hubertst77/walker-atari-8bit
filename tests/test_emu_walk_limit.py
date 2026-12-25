#!/usr/bin/env python3
"""Walker pose at the walking limit: Z/X held against the edge must not freeze a stride.

Compares the rendered frame buffers (four full game loops, as in test_emu_renderer)
for held Z/X against idle, once at the limit and once in the middle of the road.
"""
import tempfile
from pathlib import Path
from test_emu_renderer import change, initial_commands, run


def frame(tmp, tag, wx, walk_dir, walker_frame):
    cmds = initial_commands()
    cmds += [change('GAMESTATE', [1]), change('SCROLLX', [0]),
             change('adr.BUFSCROLLX', [255, 255]),
             change('WX', [wx]), change('WALKDIR', list(walk_dir.to_bytes(2, 'little', signed=True))),
             change('WALKERFRAME', [walker_frame]),
             'c 1f90 00', 'c 1f68 ee 90 1f ad 90 1f c9 05 d0 01 ea 60',
             'c %04x 20 68 1f' % __import__('test_emu_renderer').INPUT_CALL, 'bpc 1f72', 'cont',
             f'write 0800 1e87 {tmp}/{tag}_lo.bin', f'write a000 b68f {tmp}/{tag}_hi.bin']
    run(cmds)
    return (tmp / f'{tag}_lo.bin').read_bytes(), (tmp / f'{tag}_hi.bin').read_bytes()


def main():
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        for name, wx, direction in (('left', 88, -1), ('right', 136, 1)):
            for wf in (1, 2, 3, 5):  # stride phases, incl. cab-lowered and leg-extended ones
                held = frame(tmp, f'{name}{wf}h', wx, direction, wf)
                idle = frame(tmp, f'{name}{wf}i', wx, 0, wf)
                assert held == idle, f'{name} limit, phase {wf}: held key draws a frozen stride, not the idle pose'
        mid_held = frame(tmp, 'mh', 112, -1, 1)
        mid_idle = frame(tmp, 'mi', 112, 0, 1)
        assert mid_held != mid_idle, 'walking in the open must still draw a stride pose'
        print('[PASS] Atari800 walk limit: idle pose at both limits, stride pose in the open')


if __name__ == '__main__':
    main()
