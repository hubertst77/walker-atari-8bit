#!/usr/bin/env python3
"""Check sniper windows, muzzle flash and restoration in both video buffers."""
from pathlib import Path
import tempfile
import test_emu_renderer  # noqa: F401  (finds tools/)
import gr15
from test_emu_renderer import INPUT_CALL, change, initial_commands, run, set_view, view


def expected(sx, sy, flash, scroll, active):
    pixels = {(y, x): view(scroll)[y][x]
              for y in range(sy-7, sy+7) for x in range(sx//4-1, sx//4+4)}
    if not active:
        return pixels
    xb = sx//4
    data = gr15.man_art(gr15.RUN[0])
    mask = [255 ^ (b & 0xAA | (b & 0xAA) >> 1) for b in data]
    for y in range(sy-6, sy+4):
        pixels[y, xb] = pixels[y, xb+1] = 0
    for row in range(10):
        for col in range(2):
            at = sy-5+row, xb+col
            i = row*2+col
            pixels[at] = (pixels[at] & mask[i]) | data[i]
    pixels[sy+4, xb] = pixels[sy+4, xb+1] = 0xAA
    pixels[sy-1, xb+1] = 0xFF
    if flash:
        pixels[sy-2, xb+2] |= 0xC0
        pixels[sy-1, xb+2] |= 0x30
        pixels[sy, xb+2] |= 0xC0
    return pixels


def check_buffer(data, buf, expected_pixels, context):
    for (y, col), value in expected_pixels.items():
        off = (y*40 if y < 102 else 0x1000+(y-102)*40) if buf == 0 else (
            y*40 if y < 51 else 0x800+(y-51)*40)
        actual = data[off+col]
        assert actual == value, f'{context} buf={buf} y={y} xbyte={col}: ${actual:02X} != ${value:02X}'


def main():
    with tempfile.TemporaryDirectory(prefix='walker-sniper-') as name:
        tmp = Path(name)
        for sy in (24, 40, 60, 72):
            for flash in (0, 6):
                for scroll in (0, 16, 44):
                    sx = 44
                    commands = initial_commands() + [
                        change('GAMESTATE', [3]), change('OVERTIMER', [255]), *set_view(scroll),
                        change('adr.BUFSCROLLX',[255,255]),
                        change('adr.SNACT',[1,0]), change('adr.SNX',[sx,0]),
                        change('adr.SNY',[sy,0]), change('adr.SNFLASH',[flash,0]),
                        'c 1f90 00', 'c 1f68 ee 90 1f ad 90 1f c9 05 d0 01 ea 60',
                        f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f72', 'cont',
                        f'write a000 b68f {tmp}/active-hi.bin',
                        f'write 0800 1e87 {tmp}/active-lo.bin',
                        change('adr.SNACT',[0,0]), 'c 1f90 00', 'cont',
                        f'write a000 b68f {tmp}/clear-hi.bin',
                        f'write 0800 1e87 {tmp}/clear-lo.bin']
                    output = run(commands)
                    try:
                        for state in ('active','clear'):
                            pixels = expected(sx, sy, flash, scroll, state == 'active')
                            for buf, side in enumerate(('hi','lo')):
                                data = (tmp/f'{state}-{side}.bin').read_bytes()
                                check_buffer(data, buf, pixels, f'{state} sy={sy} flash={flash} scroll={scroll}')
                    except FileNotFoundError as e:
                        raise AssertionError(output[-3000:]) from e
    print('[PASS] Atari800 snipers: four window heights, flash states, all backdrops and restoration')


if __name__ == '__main__':
    main()
