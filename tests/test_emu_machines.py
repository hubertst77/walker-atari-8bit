#!/usr/bin/env python3
"""Run ATR and XEX on 64 KB (800XL), 128 KB (130XE) and XEGS configurations.

Plays from boot, forces the change to leg 2, dies there and restarts. Checks that
the art under the OS ROM survives and that every leg shows its own view.
"""
import os
from pathlib import Path
import re
import subprocess
import tempfile
from test_emu_renderer import INPUT_CALL, LISTING, ROOT, VIEW_OFS, change, initial_commands, row_addresses, sym, rolled

TARGET = re.search(r'^[ \t]*\d+[ \t]+[0-9A-F]{4} 20 ([0-9A-F]{2}) ([0-9A-F]{2})[^\n]*jsr UPDATEINPUT', LISTING, re.M)
MACHINES = {'800XL 64K': ['-xl'], '800XL 64K, BASIC on': ['-xl', '-basic'], '130XE 128K': ['-xe'], 'XEGS 64K': ['-xegs']}


def loops(n):
    return ['c 1f90 00', f'c 1f91 {n:02x}', 'cont']


def main():
    high = (ROOT / 'assets_bin/high_ram.bin').read_bytes()[:6808]
    for media in ('atr', 'xex'):
        for name, options in MACHINES.items():
            with tempfile.TemporaryDirectory() as t:
                grab = lambda tag: [f'write dfe0 fc97 {t}/{tag}', f'write 0000 97ff {t}/{tag}.ram']
                cmds = [f'bpc {INPUT_CALL:04x}', 'cont',
                        f'c 1f68 20 {TARGET[1]} {TARGET[2]} ee 90 1f ad 90 1f cd 91 1f d0 01 ea 60',
                        f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f76', *loops(120), *grab('start')]
                cmds += initial_commands()[2:] + [change('PENDINGCNT', [0]), change('WAVENUM', [4]),
                                                  change('WAVETIMER', [0]), change('SCROLLX', [VIEW_OFS[3]]), change('GAMESTATE', [0])]
                cmds += [*loops(40), *grab('leg2'), change('LIVES', [1]), change('SHIELD', [20, 0]),
                         change('BOMBTIMER', [2]), *loops(80), *grab('over'), 'c 02fc 0c',
                         *loops(30), *grab('again'), 'quit']
                args = ['atari800', '-monitor', '-nobasic', *options, '-pal', '-nosound',
                        '-no-autosave-config', '-turbo', *(['-run'] if media == 'xex' else []),
                        str(ROOT / f'build/walker{"-test" if media == "atr" else ""}.{media}')]
                out = subprocess.run(args, input='\n'.join(cmds) + '\n', text=True, cwd=ROOT, timeout=60,
                                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                     env={**os.environ, 'SDL_VIDEODRIVER': 'dummy'}).stdout
                state = {}
                for tag, leg, over in (('start', 0, 0), ('leg2', 1, 0), ('over', 1, 1), ('again', 0, 0)):
                    assert Path(t, tag).exists(), f'{media} {name}: stopped before {tag}\n{out[-1200:]}'
                    ram = Path(t, tag + '.ram').read_bytes()
                    state[tag] = (ram[sym('ZONELEG')], ram[sym('GAMESTATE')])
                    assert state[tag] == (leg, over), f'{media} {name} {tag}: leg/state {state[tag]}'
                    data = Path(t, tag).read_bytes()
                    assert data[0x220:-720] == high[:-720] and rolled(data[-720:], high[-720:]), f'{media} {name} {tag}: art under the ROM damaged'
                    rows = [data[y] + 256 * data[144 + y] for y in range(144)]
                    assert rows == row_addresses(ram[sym('SCROLLX')]), f'{media} {name} {tag}: wrong rows'
                    assert ram[sym('SCROLLX')] in VIEW_OFS[4 * leg:4 * leg + 4], f'{media} {name} {tag}: wrong view'
            print(f'[PASS] {media.upper()} on {name}: leg 1, leg 2, game over, restart')


if __name__ == '__main__':
    main()
