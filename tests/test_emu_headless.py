#!/usr/bin/env python3
"""Run ATR and XEX with SDL-dummy input and Atari800's own screenshots."""
import csv
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile
from test_emu_renderer import ROOT, sym
from verify_emu_screenshots import analyze


def main():
    flags = shlex.split(subprocess.check_output(['sdl2-config','--cflags'], text=True))
    with tempfile.TemporaryDirectory(prefix='walker-capture-') as name:
        tmp = Path(name)
        library = tmp/('probe.dylib' if sys.platform == 'darwin' else 'probe.so')
        options = ['-dynamiclib','-undefined','dynamic_lookup'] if sys.platform == 'darwin' else ['-shared','-fPIC']
        subprocess.run(['cc',*options,*flags,str(ROOT/'tests/emu_input_probe.c'),'-o',str(library)],check=True)
        names = {'FRAME':'FRAMECNT','WX':'WX','CX':'CX','CY':'CY','HEAT':'HEAT',
                 'SHOTS':'adr.PSHACT','SCROLL':'SCROLLX','STATE':'GAMESTATE','ROWS':'adr.ROW_ADDR'}
        env = {**os.environ, 'SDL_VIDEODRIVER':'dummy', 'WALKER_TRACE':str(tmp/'trace.csv'),
               'WALKER_CAPTURE':'1'}
        env['DYLD_INSERT_LIBRARIES' if sys.platform == 'darwin' else 'LD_PRELOAD'] = str(library)
        for key, value in names.items():
            env[f'WALKER_{key}'] = f'{sym(value):04x}'
        for media in ('atr','xex'):
            prefix = ROOT/'build'/f'headless-{media}'
            for old in prefix.parent.glob(prefix.name+'-*.png'):
                old.unlink()
            args = ['atari800','-turbo','-nosound','-no-autosave-config','-xl','-pal',
                    '-xl-rev','altirra','-nobasic','-no-kbdjoy0','-no-kbdjoy1',
                    '-screenshots',str(prefix)+'-###.png']
            if media == 'xex': args.append('-run')
            args.append(str(ROOT/'build'/('walker-test.atr' if media == 'atr' else 'walker.xex')))
            result = subprocess.run(args,cwd=ROOT,env=env,stdout=subprocess.PIPE,
                                    stderr=subprocess.STDOUT,text=True,timeout=30)
            assert result.returncode == 0 and (tmp/'trace.csv').exists(), result.stdout[-3000:]
            with open(tmp/'trace.csv',newline='') as f:
                rows = {int(row['tick']): {k:int(v) for k,v in row.items()} for row in csv.DictReader(f)}
            assert max(rows) >= 100 and all(row['state'] == 0 for row in rows.values()), 'Game stopped'
            assert min(rows[t]['wx'] for t in range(6,35)) < rows[5]['wx'], 'Z did not move Walker'
            assert any(rows[t]['shots'] for t in range(46,75)), 'SPACE did not fire'
            for index in range(3):
                path = Path(str(prefix)+f'-{index:03d}.png')
                assert path.exists(), f'Missing {path}: {result.stdout[-3000:]}'
                analyze(str(path))
            print(f'[PASS] Atari800 SDL headless: {media.upper()} boots, walks and fires')


if __name__ == '__main__':
    main()
