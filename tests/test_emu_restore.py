#!/usr/bin/env python3
"""Exercise the actual 6502 rectangle-restorer at video and skyline boundaries."""
from pathlib import Path
import re
import tempfile
from test_emu_renderer import INPUT_CALL, LISTING, ROOT, change, run, sym


REGION = {0: 'a000 b68f', 1: '0800 1e87', 2: 'c000 de8f'}


def main():
    start = re.search(r'^[ \t]*\d+ +([0-9A-F]{4})\s+\.local\s+RESTORERECT\b', LISTING, re.M)
    assert start
    entry = int(start[1], 16)
    section = LISTING[start.start():]
    section = section[:section.index('.local\tDRAWBACKGROUND')]
    def param(name):
        match = re.search(rf'^[ \t]*\d+\s*= ([0-9A-F]{{4}})\s+{name}\s*=', section, re.M)
        assert match, name
        return int(match[1], 16)
    params = {name:param(name) for name in ('XB','YB','WB','HB','SKIPSKY')}
    # Include the 4K row splits, sky/ground/horizon boundaries, clipping edge,
    # full initial redraw and both enabled/disabled sky restore.
    rects = [(22,81,6,48), (34,81,6,48), (0,0,40,144), (0,18,40,1), (12,49,6,4), (7,48,3,11),
             (10,54,2,11), (0,92,40,6), (38,97,2,2), (4,101,6,3),
             (8,102,4,26), (3,119,6,10), (39,128,1,1), (0,129,40,15)]
    cases = [(buf, scroll, rect, skip) for buf in (0,1,2) for scroll in (0,8,16,24)
             for rect in rects for skip in (0,1)]
    background = (ROOT/'assets_bin/berlin_a_strip.bin').read_bytes()
    with tempfile.TemporaryDirectory(prefix='walker-restore-') as name:
        tmp = Path(name)
        commands = [f'bpc {INPUT_CALL:04x}', 'cont',
                    f'c 1f68 20 {entry & 255:02x} {entry >> 8:02x} ea', 'bpc 1f6b']
        for index, (buf, scroll, (x,y,w,h), skip) in enumerate(cases):
            commands += [f'f {REGION[buf]} 77']
            commands += [change('CURBUF',[buf]), change('BUFOFF',list((144*buf).to_bytes(2,'little'))),
                         change('SCROLLX',[scroll])]
            for key, value in zip(('XB','YB','WB','HB','SKIPSKY'), (x,y,w,h,skip)):
                commands.append(f'c {params[key]:04x} {value:02x}')
            commands += ['g 1f68', 'cont',
                         f'write {REGION[buf]} {tmp}/{index}.bin']
        output = run(commands)
        for index, (buf, scroll, (x,y,w,h), skip) in enumerate(cases):
            path = tmp/f'{index}.bin'
            assert path.exists(), f'Case {index} did not finish: {output[-3000:]}'
            actual = path.read_bytes()
            reference = bytearray([0x77]*len(actual))
            for row in range(y,y+h):
                off = (row*40 if row < 51 else 0x800+(row-51)*40) if buf == 1 else (
                    row*40 if row < 102 else (0x1000,0,0x1800)[buf]+(row-102)*40)
                for col in range(x,x+w):
                    if 18 <= row < 98:
                        if skip: continue
                        value = background[(row-18)*64+scroll+col]
                    else:
                        value = 0 if row <= 129 else 0xFF
                    reference[off+col] = value
            assert actual == reference, f'buf={buf} scroll={scroll} rect={(x,y,w,h)} skip={skip}'
    print(f'[PASS] Atari800 6502 restorer: {len(cases)} rectangles across three buffer layouts')


if __name__ == '__main__':
    main()
