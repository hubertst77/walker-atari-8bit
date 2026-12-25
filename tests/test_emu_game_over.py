#!/usr/bin/env python3
"""Climber bomb on the last life: blasts finish, wreck and caption show, RETURN restarts."""
from pathlib import Path
import re
import tempfile
from test_emu_renderer import INPUT_CALL, LISTING, change, initial_commands, read_byte, run, sym, view, VIEW_OFS

TARGET = re.search(r'^[ \t]*\d+[ \t]+[0-9A-F]{4} 20 ([0-9A-F]{2}) ([0-9A-F]{2})[^\n]*jsr UPDATEINPUT', LISTING, re.M)


def main():
    with tempfile.TemporaryDirectory() as t:
        def state(leg, loops, restart=False, lives=1):
            # The hook runs the real UpdateInput, so RETURN takes the real path.
            cmds = initial_commands() + [
                change('GAMESTATE', [0]), change('LIVES', [lives]), change('SHIELD', [20, 0]),
                change('ZONELEG', [leg]), change('BOMBTIMER', [3]), change('WX', [136]),
                change('WAVETIMER', [250]), change('adr.BUFSCROLLX', [255, 255]),
                'c 1f90 00', f'c 1f68 20 {TARGET[1]} {TARGET[2]} ee 90 1f ad 90 1f cd 91 1f d0 01 ea 60',
                f'c 1f91 {loops:02x}', f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f76', 'cont']
            if restart:
                cmds += ['c 02fc 0c', 'c 1f90 00', 'c 1f91 05', 'cont']
            cmds += [f'm {sym(n):04x} l1' for n in ('GAMESTATE', 'LIVES', 'ZONELEG', 'WAVENUM')]
            cmds += [f'm {sym("adr.EXPACT") + i:04x} l1' for i in range(3)]
            cmds += [f'write a000 b68f {t}/hi', f'write 0800 1e87 {t}/lo', f'write c000 de8f {t}/third', f'write 9d00 9fff {t}/players']
            out = run(cmds)
            values = {n: read_byte(out, sym(n)) for n in ('GAMESTATE', 'LIVES', 'ZONELEG', 'WAVENUM')}
            values['EXP'] = sum(read_byte(out, sym('adr.EXPACT') + i) for i in range(3))
            return values, Path(t, 'hi').read_bytes(), Path(t, 'lo').read_bytes()

        v, *_ = state(0, 20, lives=2)
        assert v['GAMESTATE'] == 0 and v['LIVES'] == 1, f'a spare life must keep the game running: {v}'
        for leg in (0, 1):
            v, *_ = state(leg, 20)
            assert v['GAMESTATE'] == 1 and v['EXP'] > 0, f'no destruction sequence: {v}'
            v, hi, lo = state(leg, 90)
            assert v['GAMESTATE'] == 1 and v['EXP'] == 0, f'explosion frozen after death: {v}'
            for data in (hi, lo):
                changed = sum(data[y * 40 + x] != view(VIEW_OFS[0])[y][x] for y in range(3, 19) for x in range(10, 28))
                assert changed > 80, f'no caption ({changed} cells)'
            players = Path(t, 'players').read_bytes()
            assert not any(players[256 * p + line] for p in range(3) for line in range(113, 137)), 'cab still intact'
            assert any(players[256 * p + line] for p in range(3) for line in range(137, 161)), 'no wreck'
            v, hi, lo = state(leg, 90, restart=True)
            assert (v['GAMESTATE'], v['LIVES'], v['ZONELEG'], v['WAVENUM']) == (0, 3, 0, 1), f'restart: {v}'
            assert all(hi[y * 40:y * 40 + 40] == view(VIEW_OFS[0])[y] for y in range(3, 20)), 'caption left in buffer 0'
            third = Path(t, 'third').read_bytes()
            assert all(third[y * 40:y * 40 + 40] == view(VIEW_OFS[0])[y] for y in range(3, 20)), 'caption left in buffer 2'
            assert all(lo[y * 40:y * 40 + 40] == view(VIEW_OFS[0])[y] for y in range(3, 20)), 'caption left in buffer 1'
    print('[PASS] Atari800 game over: blasts finish, wreck, caption, RETURN restarts from both legs')


if __name__ == '__main__':
    main()
