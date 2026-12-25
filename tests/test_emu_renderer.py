#!/usr/bin/env python3
"""Exercise Atari800 video buffers, display lists and wave transitions.

Uses the Atari800 monitor to seed deterministic states in an ATR run. It does
not patch the game file and does not replace a real player or hardware test.
"""
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LISTING = (ROOT / 'build/walker.lst').read_text(errors='replace')
MEDIA = ROOT / 'build/walker.atr'


def sym(name):
    m = re.search(rf'^[ \t]*\d+\s*= ([0-9A-F]{{4}})\s+{re.escape(name)}\s*=', LISTING, re.M)
    assert m, f'Missing symbol {name}'
    return int(m[1], 16)


INPUT_CALL = int(re.search(r'^[ \t]*\d+[ \t]+([0-9A-F]{4}) +[^\n]*?\bjsr UPDATEINPUT\b', LISTING, re.M)[1], 16)
CLEAR = {'adr.SOLACT': 6, 'adr.TANKACT': 2, 'adr.MINEACT': 3,
         'adr.SNACT': 2, 'adr.PARAACT': 3, 'adr.BOMBACT': 3,
         'adr.EXPACT': 3, 'adr.PSHACT': 3, 'adr.ESHACT': 4,
         'HELIACT': 1, 'CLIMBERACT': 1, 'BOMBTIMER': 1,
         'BOMBERACT': 1, 'PLANEACT': 1, 'TRUCKACT': 1,
         'TOWERACT': 1, 'TRAINACT': 1, 'CRATEACT': 1}


def change(name, data):
    return f'c {sym(name):04x} ' + ' '.join(f'{value:02x}' for value in data)


def run(commands):
    result = subprocess.run(
        ['atari800', '-monitor', '-xl', '-pal', '-xl-rev', 'altirra',
         '-nobasic', '-nosound', '-no-autosave-config', '-turbo', str(MEDIA)],
        input='\n'.join(commands + ['quit']) + '\n', text=True,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30,
        cwd=ROOT, env={**os.environ, 'SDL_VIDEODRIVER': 'dummy'})
    if result.returncode:
        raise RuntimeError(result.stdout[-4000:])
    return result.stdout


def initial_commands():
    return [f'bpc {INPUT_CALL:04x}', 'cont',
            *(change(name, [0] * n) for name, n in CLEAR.items())]


def check_render(tmp):
    panorama = (ROOT / 'assets_bin/berlin_a_strip.bin').read_bytes()
    for scroll in (0, 8, 16, 24):
        cmds = initial_commands()
        cmds += [change('GAMESTATE', [3]), change('OVERTIMER', [255]), change('SCROLLX', [scroll]),
                 change('adr.BUFSCROLLX', [255, 255]),
                 # Count four complete game loops, then stop in the hook.
                 'c 1f90 00', 'c 1f68 ee 90 1f ad 90 1f c9 05 d0 01 ea 60',
                 f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f72', 'cont',
                 f'write 0800 1e87 {tmp}/lo.bin',
                 f'write a000 b68f {tmp}/hi.bin',
                 f'write c000 de8f {tmp}/third.bin',
                 f'write bc00 be1e {tmp}/tables.bin', f'write f800 fb5f {tmp}/rows.bin']
        output = run(cmds)
        try:
            low = (tmp / 'lo.bin').read_bytes()
            high = (tmp / 'hi.bin').read_bytes()
            third = (tmp / 'third.bin').read_bytes()
            table = (tmp / 'tables.bin').read_bytes()
            rows = (tmp / 'rows.bin').read_bytes()
        except FileNotFoundError as e:
            raise AssertionError(f'Emulator failed to reach rendering breakpoint: {output[-2000:]}') from e
        for buf, data in enumerate((high, low, third)):
            for y in range(144):
                offset = (y * 40 if y < 51 else 0x800 + (y - 51) * 40) if buf == 1 else (
                    y * 40 if y < 102 else (0x1000, 0, 0x1800)[buf] + (y - 102) * 40)
                for x in range(28):  # outside the Walker and gun
                    if 18 <= y < 98:
                        expected = panorama[(y - 18) * 64 + scroll + x]
                    elif y <= 129:
                        expected = 0
                    elif y == 134:
                        expected = 0 if x % 4 == 0 else 0xFF
                    elif y > 129:
                        expected = 0xFF
                    else:
                        expected = 0
                    actual = data[offset + x]
                    assert actual == expected, (f'buf={buf} scroll={scroll} x={x} y={y}: '
                                                f'${actual:02X} != ${expected:02X}')
        for start in (0xBC00, 0xBCB5, 0xBD6A):
            off = start - 0xBC00
            pos = off + 3
            for y in range(144):
                lms = y in (0, 51 if start == 0xBCB5 else 102)
                assert table[pos] == (0x4F if lms else 0x8F if y in (45,79,128) else 0x0F), (start,y)
                pos += 3 if lms else 1
            assert table[pos:pos+4] == bytes((0x90,0x4E,0,0xB8))
            assert table[off + 178:off + 181] == bytes((0x41, start & 255, start >> 8)), (
                f'Corrupt display list JVB at ${start:04X}')
        addresses = [int.from_bytes(rows[2*i:2*i + 2], 'little') for i in range(432)]
        expected = [0xA000 + y*40 if y < 102 else 0xB000 + (y-102)*40 for y in range(144)]
        expected += [0x0800 + y*40 if y < 51 else 0x1000 + (y-51)*40 for y in range(144)]
        expected += [0xC000 + y*40 if y < 102 else 0xD800 + (y-102)*40 for y in range(144)]
        assert addresses == expected, 'Row-address table was overwritten or generated incorrectly'
    print('[PASS] Atari800: three display lists, 432 row addresses and four static backgrounds')


def read_byte(output, address):
    match = re.search(rf'^{address:04X}: ([0-9A-F]{{2}})\b', output, re.M)
    assert match, f'No monitor result for ${address:04X}'
    return int(match[1], 16)


def check_transition(tmp):
    cmds = initial_commands() + [change('WAVETIMER', [0]),
                                'cont', f'm {sym("WAVENUM"):04x} l1',
                                f'm {sym("SCROLLX"):04x} l1']
    output = run(cmds)
    assert read_byte(output, sym('WAVENUM')) == 2
    assert read_byte(output, sym('SCROLLX')) == 8
    cmds = initial_commands() + [change('WAVETIMER', [0]), change('WAVENUM', [4]),
                                change('SCROLLX', [24]), 'cont',
                                f'm {sym("ZONELEG"):04x} l1', f'm {sym("SCROLLX"):04x} l1']
    bg = sym('adr.BG_BERLIN_DATA')
    cmds.append(f'write {bg:04x} {bg+5119:04x} {tmp}/berlinb.bin')
    output = run(cmds)
    assert read_byte(output, sym('ZONELEG')) == 1
    assert read_byte(output, sym('SCROLLX')) == 0
    assert (tmp / 'berlinb.bin').read_bytes() == (ROOT / 'assets_bin/berlin_b_strip.bin').read_bytes()
    print('[PASS] Atari800: wave advances by 8 bytes; leg 2 loads BERLINB at offset 0')


def main():
    with tempfile.TemporaryDirectory(prefix='walker-emu-') as name:
        tmp = Path(name)
        check_render(tmp)
        check_transition(tmp)


if __name__ == '__main__':
    main()
