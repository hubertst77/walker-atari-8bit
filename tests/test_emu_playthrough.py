#!/usr/bin/env python3
"""Play the whole stage with random walking, aiming and constant fire.

No enemy is ever removed by the test. Shield and lives are refilled, so this proves
progress (waves, leg 2, train, clear, restart) and stability, not fair difficulty.
"""
import os
import random
import re
import subprocess
import tempfile
from pathlib import Path
from test_emu_renderer import INPUT_CALL, LISTING, ROOT, change, rolled, sym
from test_emu_machines import TARGET

FIRE = int(re.search(r'^[ \t]*\d+ +([0-9A-F]{4})\s+\.local\s+FIREPLAYERSHOT\b', LISTING, re.M)[1], 16)
ROUNDS, TICKS = 400, 40
CAMPAIGN = (ROOT / 'assets_bin/campaign.bin').read_bytes()
FIXED = {'lists': 'bc00 be1e', 'rows': 'fc98 fff7', 'vectors': 'fffa ffff', 'font': 'e100 e1ff',
         'art': 'e200 f9c7', 'clean1': 'b690 b7a7', 'clean2': 'be20 bfff'}      # bodies may lie on the street itself


def word(value):
    return f'{value & 255:02x} {value >> 8:02x}'


def main():
    for media, option, seed in (('atr', '-xl', 1), ('xex', '-xe', 2)):
        rng = random.Random(seed)
        with tempfile.TemporaryDirectory() as t:
            dump = lambda tag: [f'write {area} {t}/{name}{tag}' for name, area in FIXED.items()]
            cmds = [f'bpc {INPUT_CALL:04x}', 'cont', *dump(0),
                    f'c 1f68 20 {TARGET[1]} {TARGET[2]} 20 {word(FIRE)} ee 90 1f ad 90 1f cd 91 1f d0 01 ea '
                    f'ad 92 1f 8d {word(sym("WALKDIR"))} ad 93 1f 8d {word(sym("WALKDIR") + 1)} 60',
                    f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f79', f'c 1f91 {TICKS:02x}']
            for i in range(ROUNDS):
                walk = rng.choice((0, 1, -1)).to_bytes(2, 'little', signed=True)
                cmds += ['c 1f90 00', f'c 1f92 {walk[0]:02x} {walk[1]:02x}',
                         change('CX', [rng.randrange(6, 140)]), change('CY', [rng.randrange(30, 124)]),
                         change('LIVES', [3]), change('SHIELD', [100, 0]), 'cont',
                         *(f'm {sym(n):04x} l1' for n in ('ZONELEG', 'WAVENUM', 'TRAINACT', 'GAMESTATE', 'ZONENUM'))]
                if i % 20 == 19:
                    cmds.append('c 02fc 0c')  # RETURN, ignored while playing
            cmds += [*dump(1), 'quit']
            args = ['atari800', '-monitor', option, '-pal', '-nobasic', '-nosound', '-no-autosave-config',
                    '-turbo', *(['-run'] if media == 'xex' else []), str(ROOT / f'build/walker{"-test" if media == "atr" else ""}.{media}')]
            out = subprocess.run(args, input='\n'.join(cmds) + '\n', text=True, cwd=ROOT, timeout=240,
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                 env={**os.environ, 'SDL_VIDEODRIVER': 'dummy'}).stdout
            get = lambda n: [int(v, 16) for v in re.findall(rf'^> m {sym(n):04x} l1\s*\n{sym(n):04X}: ([0-9A-F]{{2}})', out, re.M)]
            # The monitor prints whole lines, so read each address from its own query only.
            seen = list(zip(*(get(n) for n in ('ZONELEG', 'WAVENUM', 'TRAINACT', 'GAMESTATE', 'ZONENUM'))))
            assert len(seen) == ROUNDS, f'{media}: stopped after {len(seen)} rounds\n{out[-1000:]}'
            assert any(s[2] for s in seen), f'{media}: the train never came: {seen[-1]}'
            clear = next((i for i, s in enumerate(seen) if s[3] == 2), None)
            assert clear is not None, f'{media}: stage not cleared: {seen[-1]}'
            assert any(s[0] == 0 and s[3] == 0 for s in seen[clear:]), f'{media}: no restart after the clear'
            zone = seen[-1][4]
            assert zone == (1 if media == 'atr' else 0), f'{media}: ended in zone {zone}'
            for name in FIXED:
                before, after = Path(t, name + '0').read_bytes(), Path(t, name + '1').read_bytes()
                if name == 'art' and zone:      # the loader brought another panorama
                    before = before[:720] + CAMPAIGN[(48 * zone + 21) * 256:][:5368]
                if name.startswith('clean') and zone:
                    street = CAMPAIGN[(48 * zone + 21) * 256 + 5368:][:720]
                    before = street[:280] if name == 'clean1' else street[240:]
                assert (rolled(after, before) if name.startswith('clean') else before == after), f'{media}: {name} damaged'
            print(f'[PASS] {media.upper()} {option}: stage cleared after {(clear + 1) * TICKS} ticks, restarted, '
                  f'{ROUNDS * TICKS} ticks played, zone {zone} at the end, no enemy removed')


if __name__ == '__main__':
    main()
