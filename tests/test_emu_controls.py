#!/usr/bin/env python3
"""Send SDL keyboard events and observe game state per Atari800 VBL.

Requires a dynamically linked Atari800 exporting MEMORY_mem, plus SDL2 headers
and a C compiler. It measures simulated input-to-state response, not display or
physical joystick latency. The SDL injector handles letter TEXTINPUT events.
"""
import collections
import csv
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile
import re
from test_emu_renderer import ROOT, sym



def check_pace(times):
    """With three buffers a tick may start 1 VBL after a late one, but the
    average must stay at 25 ticks/s: any ten ticks take at least 19 VBL."""
    assert len(times) > 20
    fastest = min(b - a for a, b in zip(times, times[10:]))
    assert fastest >= 19, f'Game sped up: ten ticks in {fastest} VBL'


def main():
    flags = shlex.split(subprocess.check_output(['sdl2-config', '--cflags'], text=True))
    with tempfile.TemporaryDirectory(prefix='walker-input-') as name:
        tmp = Path(name)
        library = tmp / ('probe.dylib' if sys.platform == 'darwin' else 'probe.so')
        compile_options = ['-dynamiclib', '-undefined', 'dynamic_lookup'] if sys.platform == 'darwin' else ['-shared', '-fPIC']
        subprocess.run(['cc', *compile_options, *flags, str(ROOT/'tests/emu_input_probe.c'), '-o', str(library)], check=True)
        names = {'FRAME':'FRAMECNT', 'WX':'WX', 'CX':'CX', 'CY':'CY', 'HEAT':'HEAT',
                 'SHOTS':'adr.PSHACT', 'SCROLL':'SCROLLX', 'STATE':'GAMESTATE', 'ROWS':'adr.ROW_ADDR',
                 'SOLACT':'adr.SOLACT', 'SOLX':'adr.SOLX', 'SOLCD':'adr.SOLCD',
                 'TANKACT':'adr.TANKACT', 'TANKX':'adr.TANKX', 'TANKHP':'adr.TANKHP', 'TANKCD':'adr.TANKCD',
                 'SNACT':'adr.SNACT', 'SNX':'adr.SNX', 'SNY':'adr.SNY', 'SNCD':'adr.SNCD'}
        env = {**os.environ, 'SDL_VIDEODRIVER':'dummy', 'WALKER_TRACE':str(tmp/'trace.csv')}
        env['DYLD_INSERT_LIBRARIES' if sys.platform == 'darwin' else 'LD_PRELOAD'] = str(library)
        for key, value in names.items():
            env[f'WALKER_{key}'] = f'{sym(value):04x}'
        checks = [(5,35,'wx',-1,'Z'), (45,75,'wx',1,'X'),
                  (125,155,'cx',-1,'J'), (165,195,'cx',1,'L'),
                  (205,235,'cy',-1,'I'), (245,275,'cy',1,'K'),
                  (285,315,'cx',-1,'left'), (325,355,'cx',1,'right'),
                  (365,395,'cy',-1,'up'), (405,435,'cy',1,'down')]
        for dense in (False, True):
            if dense: env['WALKER_DENSE'] = '1'
            args = ['atari800', '-turbo', '-nosound', '-no-autosave-config', '-xl', '-pal',
                    '-xl-rev', 'altirra', '-nobasic', '-no-kbdjoy0', '-no-kbdjoy1', str(ROOT/'build/walker-test.atr')]
            result = subprocess.run(args, cwd=ROOT, env=env, stdout=subprocess.PIPE,
                                    stderr=subprocess.STDOUT, text=True, timeout=30)
            assert result.returncode == 0 and (tmp/'trace.csv').exists(), result.stdout[-3000:]
            with open(tmp/'trace.csv', newline='') as f:
                rows = {int(row['tick']): {k:int(v) for k,v in row.items()} for row in csv.DictReader(f)}
            assert max(rows) >= 450 and all(row['state'] == 0 for row in rows.values()), 'Game stopped'
            assert len({row['scroll'] for row in rows.values()}) == 1, 'Backdrop moved during active wave'
            delays = []
            for start, end, field, direction, key in checks:
                baseline = rows[start][field]
                first = next((t for t in range(start+1, end) if (rows[t][field]-baseline)*direction > 0), None)
                assert first is not None, f'{key}: no response'
                delays.append(first - start)
                assert rows[end+5][field] == rows[end+9][field], f'{key}: movement continued after release'
            fire = next((t for t in range(86,115) if rows[t]['heat'] > rows[85]['heat']), None)
            assert fire is not None and any(rows[t]['shots'] for t in range(86,115)), 'SPACE: no shot'
            delays.append(fire - 85)
            times = [t for t in range(2, 451) if rows[t]['frame'] != rows[t-1]['frame']]
            gaps = collections.Counter(b-a for a,b in zip(times,times[1:]))
            check_pace(times)
            print(f'[PASS] Atari800 controls {"dense" if dense else "normal"}: '
                  f'input-to-state {min(delays)}..{max(delays)} VBL, frame gaps {dict(sorted(gaps.items()))}')

        # A keyboard-mapped joystick feeds the emulator's actual PORT/TRIG
        # path. Disable user-specific bindings by using a temporary config.
        source = Path.home()/'.atari800.cfg'
        config_text = source.read_text() if source.exists() else ''
        bindings = {'SDL2_JOY_PORT_0_MODE': '1', 'SDL2_JOY_0_LEFT': '1073741904',
                    'SDL2_JOY_0_RIGHT': '1073741903', 'SDL2_JOY_0_UP': '1073741906',
                    'SDL2_JOY_0_DOWN': '1073741905', 'SDL2_JOY_0_TRIGGER': '1073742052'}
        for key, value in bindings.items():
            config_text = re.sub(rf'^{key}=.*$', '', config_text, flags=re.M)
            config_text += f'\n{key}={value}\n'
        config = tmp/'atari800.cfg'
        config.write_text(config_text)
        env['WALKER_JOYSTICK'] = '1'
        joystick_checks = [(5,35,'cx',-1,'left'), (45,75,'cx',1,'right'),
                           (85,115,'cy',-1,'up'), (125,155,'cy',1,'down'),
                           (165,195,'wx',-1,'Z + trigger'), (205,235,'wx',1,'X + trigger')]
        for dense in (False, True):
            if dense: env['WALKER_DENSE'] = '1'
            else: env.pop('WALKER_DENSE', None)
            args = ['atari800', '-config', str(config), '-turbo', '-nosound', '-no-autosave-config',
                    '-xl', '-pal', '-xl-rev', 'altirra', '-nobasic', '-kbdjoy0', '-no-kbdjoy1',
                    str(ROOT/'build/walker-test.atr')]
            result = subprocess.run(args, cwd=ROOT, env=env, stdout=subprocess.PIPE,
                                    stderr=subprocess.STDOUT, text=True, timeout=30)
            assert result.returncode == 0 and (tmp/'trace.csv').exists(), result.stdout[-3000:]
            with open(tmp/'trace.csv', newline='') as f:
                rows = {int(row['tick']): {k:int(v) for k,v in row.items()} for row in csv.DictReader(f)}
            assert max(rows) >= 450 and all(row['state'] == 0 for row in rows.values()), 'Game stopped'
            assert len({row['scroll'] for row in rows.values()}) == 1, 'Backdrop moved during active wave'
            delays = []
            for start, end, field, direction, key in joystick_checks:
                baseline = rows[start][field]
                first = next((t for t in range(start+1, end) if (rows[t][field]-baseline)*direction > 0), None)
                assert first is not None, f'joystick {key}: no response'
                delays.append(first - start)
                assert rows[end+5][field] == rows[end+9][field], f'joystick {key}: movement continued after release'
            for start, end in ((165,195), (205,235)):
                assert any(rows[t]['shots'] for t in range(start+1,end)), 'No shot while walking and holding trigger'
            times = [t for t in range(2, 451) if rows[t]['frame'] != rows[t-1]['frame']]
            gaps = collections.Counter(b-a for a,b in zip(times,times[1:]))
            check_pace(times)
            print(f'[PASS] Atari800 joystick {"dense" if dense else "normal"}: '
                  f'input-to-state {min(delays)}..{max(delays)} VBL, frame gaps {dict(sorted(gaps.items()))}')


if __name__ == '__main__':
    main()
