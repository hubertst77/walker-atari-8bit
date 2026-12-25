#!/usr/bin/env python3
"""Check two-pixel player shots and their cleanup at byte/screen boundaries."""
from pathlib import Path
import tempfile
from test_emu_renderer import INPUT_CALL, ROOT, change, initial_commands, run


def bg_value(data, scroll, y, col):
    if 18 <= y < 98:
        return data[(y-18)*64+scroll+col]
    if y <= 129:
        return 0
    if y == 134 and col % 4 == 0:
        return 0
    return 0xFF


def main():
    background = (ROOT/'assets_bin/berlin_a_strip.bin').read_bytes()
    count = 0
    with tempfile.TemporaryDirectory(prefix='walker-shots-') as name:
        tmp = Path(name)
        for scroll in (0,24):
            for x in (0,1,2,3,155,156,157,158,159):
                for y in (50,97,128,143):
                    commands = initial_commands() + [
                        change('GAMESTATE', [3]), change('OVERTIMER', [255]), change('SCROLLX',[scroll]),
                        change('adr.BUFSCROLLX',[255,255]),
                        change('adr.PSHACT',[1,0,0]), change('adr.PSHX',[x,0,0]),
                        change('adr.PSHY',[y,0,0]),
                        'c 1f90 00', 'c 1f68 ee 90 1f ad 90 1f c9 05 d0 01 ea 60',
                        f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f72', 'cont',
                        f'write a000 b68f {tmp}/active-hi.bin',
                        f'write 0800 1e87 {tmp}/active-lo.bin',
                        change('adr.PSHACT',[0,0,0]), 'c 1f90 00', 'cont',
                        f'write a000 b68f {tmp}/clear-hi.bin',
                        f'write 0800 1e87 {tmp}/clear-lo.bin']
                    output = run(commands)
                    try:
                        for state in ('active','clear'):
                            for buf, side in enumerate(('hi','lo')):
                                data = (tmp/f'{state}-{side}.bin').read_bytes()
                                off = (y*40 if y < 102 else 0x1000+(y-102)*40) if buf == 0 else (
                                    y*40 if y < 51 else 0x800+(y-51)*40)
                                for col in range(max(0,x//4-1), min(40,x//4+3)):
                                    expected = bg_value(background, scroll, y, col)
                                    if state == 'active':
                                        for px in (x,x+1):
                                            if px < 160 and px//4 == col:
                                                expected |= 0xC0 >> ((px%4)*2)
                                    actual = data[off+col]
                                    assert actual == expected, (f'{state} buf={buf} scroll={scroll} x={x} '
                                        f'y={y} col={col}: ${actual:02X} != ${expected:02X}')
                    except FileNotFoundError as e:
                        raise AssertionError(output[-3000:]) from e
                    count += 1
    print(f'[PASS] Atari800 player shots: {count} positions, both buffers and background cleanup')


if __name__ == '__main__':
    main()
