#!/usr/bin/env python3
"""Atari800's own screenshots of chosen waves. Usage: tools/real_shots.py OUTDIR [atr|xex] [emulator options]

Seeds the wave in RAM through the SDL input probe, then walks (Z), fires and captures.
"""
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tests'))
from test_emu_renderer import CLEAR, sym  # noqa: E402

SHOTS = '{60,61, 62,90, 70,96, 80,81, 150,151}'


def main():
    out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
    media = sys.argv[2] if len(sys.argv) > 2 else 'atr'
    options = sys.argv[3:] or ['-xl']
    src = (ROOT / 'tests/emu_input_probe.c').read_text()
    src = src.replace('capture_at[] = {2,3, 5,35, 45,75, 80,81, 90,91}', f'capture_at[] = {SHOTS}')
    assert SHOTS in src
    clear = ''.join(f'mem[{sym(n) + i}]=0;' for n, k in CLEAR.items() for i in range(k))
    seed = (f'ready = 1; if (atoi(getenv("WALKER_WAVE"))) {{ {clear} mem[{sym("PENDINGCNT")}]=0; '
            f'mem[{sym("WAVETIMER")}]=0; int w = atoi(getenv("WALKER_WAVE"))-1; mem[{sym("ZONELEG")}]=w/4; '
            f'mem[{sym("WAVENUM")}]=w%4; if (w%4==0) {{ mem[{sym("ZONELEG")}]=w/4-1; mem[{sym("WAVENUM")}]=4; }} }}')
    src = src.replace('ready = 1;', seed, 1).replace('? 100u :', '? 170u :')
    flags = shlex.split(subprocess.check_output(['sdl2-config', '--cflags'], text=True))
    names = {'FRAME': 'FRAMECNT', 'WX': 'WX', 'CX': 'CX', 'CY': 'CY', 'HEAT': 'HEAT', 'SHOTS': 'adr.PSHACT',
             'SCROLL': 'SCROLLX', 'STATE': 'GAMESTATE', 'ROWS': 'adr.ROW_ADDR'}
    with tempfile.TemporaryDirectory() as t:
        Path(t, 'p.c').write_text(src)
        subprocess.run(['cc', '-shared', '-fPIC', *flags, f'{t}/p.c', '-o', f'{t}/p.so'], check=True)
        for wave in range(8):
            env = {**os.environ, 'SDL_VIDEODRIVER': 'dummy', 'WALKER_TRACE': f'{t}/trace.csv', 'WALKER_CAPTURE': '1',
                   'WALKER_WAVE': str(wave), 'LD_PRELOAD': f'{t}/p.so',
                   **{f'WALKER_{k}': f'{sym(v):04x}' for k, v in names.items()}}
            args = ['atari800', '-turbo', '-nosound', '-no-autosave-config', '-pal', '-nobasic', *options,
                    '-screenshots', f'{out}/{media}-w{wave + 1}-###.png',
                    *(['-run'] if media == 'xex' else []), str(ROOT / f'build/walker.{media}')]
            subprocess.run(args, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60, check=True)


if __name__ == '__main__':
    main()
