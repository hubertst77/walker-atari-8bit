#!/usr/bin/env python3
"""Clear the zone four times and compare what the disk loader left in memory.

ATR: Berlin -> LA -> Middle East -> War 2420 -> Berlin, dying once on the way.
XEX has no disk behind it and must stay in Berlin.
"""
import os
import re
from pathlib import Path
import subprocess
import tempfile
from test_emu_renderer import INPUT_CALL, ROOT, change, row_addresses, sym
from test_emu_machines import TARGET, loops

CAMPAIGN = (ROOT / 'assets_bin/campaign.bin').read_bytes()
SIZE = 51 * 256
INC = (ROOT / 'src/generated/stage1_assets.inc').read_text()


def main():
    # step, state forced before RETURN, zone expected afterwards
    steps = [(2, 1), (1, 1), (2, 2), (2, 3), (1, 3), (2, 0), (2, 1)]
    for media, option in (('atr', '-xl'), ('atr', '-xe'), ('xex', '-xl')):
        with tempfile.TemporaryDirectory() as t:
            cmds = [f'bpc {INPUT_CALL:04x}', 'cont',
                    f'c 1f68 20 {TARGET[1]} {TARGET[2]} ee 90 1f ad 90 1f cd 91 1f d0 01 ea 60',
                    f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f76', *loops(30)]
            for i, (state, _) in enumerate(steps):
                cmds += [change('GAMESTATE', [state]), change('SCORE', [0x34, 0x12]), change('OVERTIMER', [0]), *loops(4),
                         'c 02fc 0c', *loops(12), change('LIVES', [3]), f'write 0000 9aff {t}/{i}.low', f'write dfe0 ffff {t}/{i}.high']
            args = ['atari800', '-monitor', option, '-pal', '-nobasic', '-nosound', '-no-autosave-config', '-turbo',
                    *(['-run'] if media == 'xex' else []), str(ROOT / f'build/walker{"-test" if media == "atr" else ""}.{media}')]
            out = subprocess.run(args, input='\n'.join(cmds + ['quit']) + '\n', text=True, cwd=ROOT, timeout=90,
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                 env={**os.environ, 'SDL_VIDEODRIVER': 'dummy'}).stdout
            walker = (ROOT / 'assets_bin/high_ram.bin').read_bytes()[:720]
            for i, (state, zone) in enumerate(steps):
                assert Path(t, f'{i}.high').exists(), f'{media} {option}: stopped before step {i}\n{out[-1500:]}'
                low, high = Path(t, f'{i}.low').read_bytes(), Path(t, f'{i}.high').read_bytes()
                where = f'{media} {option} step {i}'
                if media == 'xex':
                    zone = 0
                want = CAMPAIGN[zone * SIZE:][:SIZE]
                assert low[sym('ZONENUM')] == zone, f'{where}: zone {low[sym("ZONENUM")]}, expected {zone}'
                assert low[sym('GAMESTATE')] == 0, f'{where}: not playing'
                assert low[sym('HUDMESSAGE')] != 255, f'{where}: LOADING left in the panel'
                info = sym('adr.ZONE_INFO')
                assert low[info:info + 119] == want[:119], f'{where}: zone table'
                art = sym('adr.BG_BERLIN_DATA')
                assert low[art:art + 5104] == want[256:256 + 5104], f'{where}: upper rows'
                assert high[0xE4D0 - 0xDFE0:0xFC98 - 0xDFE0] == want[21 * 256:21 * 256 + 6088], f'{where}: lower rows'
                assert high[0xE200 - 0xDFE0:0xE4D0 - 0xDFE0] == walker, f'{where}: walker players damaged'
                rows = [high[y] + 256 * high[144 + y] for y in range(144)]
                assert rows == row_addresses(low[sym('SCROLLX')]), f'{where}: row table'
                size = 768 if zone else 140
                assert low[0x9800:0x9800 + size] == want[45 * 256:45 * 256 + size], f'{where}: boss art'
                at, cars = sym('adr.SPR_TANK_D'), bytearray(want[48 * 256:48 * 256 + 710])
                turn, wheels = sym('adr.WHEEL_TURN') - at, sym('adr.SPR_TRUCK_D') - at + 54
                other = bytearray(cars)          # the second picture of the wheels, if something has driven
                for k in range(30):
                    other[wheels + k if k < 18 else 36 + k - 18] ^= cars[turn + k]
                assert turn == 680 and low[at:at + 710] in (cars, other), f'{where}: vehicles'
                blue = 0x340 + int(re.search(r'SHP_HELI = (\d+)', INC)[1])
                assert low[blue:blue + 48] == want[48 * 256 + 710:][:48], f'{where}: blue bodies'
                shades = (low[0x2C4], low[0x2C5], low[0x2C6], low[0x695], low[0x690])
                assert shades == tuple(want[40:45]), f'{where}: palette {shades}'
                score = low[sym('SCORE')] + 256 * low[sym('SCORE') + 1]
                assert (score >= 0x1234) == (state == 2 and zone != 0 and media == 'atr'), f'{where}: score {score}'
        print(f'[PASS] {media.upper()} {option}: {len(steps)} restarts, zones, palettes and score as expected')


if __name__ == '__main__':
    main()
