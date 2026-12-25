#!/usr/bin/env python3
"""Exercise Atari800 video buffers, display lists and wave transitions.

Uses the Atari800 monitor to seed deterministic states in an ATR run. It does
not patch the game file and does not replace a real player or hardware test.
"""
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LISTING = (ROOT / 'build/walker.lst').read_text(errors='replace')
MEDIA = ROOT / 'build/walker-test.atr'
sys.path.insert(0, str(ROOT / 'tools'))
import gr15  # noqa: E402

VIEW_OFS = gr15.VIEWS
_pano = gr15.panorama()
_views = {}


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


def view(offset):
    """Expected clean frame, 144 rows of 40 bytes, straight from the asset builder."""
    if offset not in _views:
        _views[offset] = [bytes(int(b) for b in row) for row in gr15.view(offset, _pano)]
    return _views[offset]


def row_addresses(offset):
    low = sym('adr.BG_BERLIN_DATA')
    return ([low + 88 * y + offset for y in range(58)] + [0xE4D0 + 88 * y + offset for y in range(61)] +
            [0xF9C8 + 40 * (y - 119) for y in range(119, 137)] + [0xB690 + 40 * (y - 137) for y in range(137, 144)])


def set_view(offset):
    """Monitor commands with the effect of SetView(offset)."""
    rows = row_addresses(offset)
    cmds = [change('SCROLLX', [offset])]
    for base, values in ((0xDFE0, [a & 255 for a in rows]), (0xE070, [a >> 8 for a in rows])):
        cmds += [f'c {base + i:04x} ' + ' '.join(f'{v:02x}' for v in values[i:i + 16]) for i in range(0, 144, 16)]
    return cmds


def rolled(rows, original):
    """Rows of 40 bytes, all turned to the right by the same number of bytes?"""
    cut = lambda data: [data[i:i + 40] for i in range(0, len(data), 40)]
    a, b = cut(rows), cut(original)
    return len(a) == len(b) and any(all(x == y[40 - k:] + y[:40 - k] for x, y in zip(a, b)) for k in range(40))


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
    for scroll in sorted(VIEW_OFS):
        panorama = view(scroll)
        cmds = initial_commands()
        cmds += [change('GAMESTATE', [3]), change('OVERTIMER', [255]), *set_view(scroll),
                 change('adr.BUFSCROLLX', [255, 255]),
                 # Count four complete game loops, then stop in the hook.
                 'c 1f90 00', 'c 1f68 ee 90 1f ad 90 1f c9 05 d0 01 ea 60',
                 f'c {INPUT_CALL:04x} 20 68 1f', 'bpc 1f72', 'cont',
                 f'write 0800 1e87 {tmp}/lo.bin',
                 f'write a000 b68f {tmp}/hi.bin',
                 f'write c000 de8f {tmp}/third.bin',
                 f'write bc00 be1e {tmp}/tables.bin', f'write fc98 fff7 {tmp}/rows.bin']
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
                    expected = panorama[y][x]
                    actual = data[offset + x]
                    assert actual == expected, (f'buf={buf} scroll={scroll} x={x} y={y}: '
                                                f'${actual:02X} != ${expected:02X}')
        for start in (0xBC00, 0xBCB5, 0xBD6A):
            off = start - 0xBC00
            pos = off + 3
            for y in range(144):
                lms = y in (0, 51 if start == 0xBCB5 else 102)
                assert table[pos] == (0x4E if lms else 0x8E if y in (79, 114, 127) else 0x0E), (start,y)
                pos += 3 if lms else 1
            assert table[pos:pos+4] == bytes((0x90,0x4E,0,0xB8))
            assert table[off + 178:off + 181] == bytes((0x41, start & 255, start >> 8)), (
                f'Corrupt display list JVB at ${start:04X}')
        addresses = [int.from_bytes(rows[2*i:2*i + 2], 'little') for i in range(432)]
        expected = [0xA000 + y*40 if y < 102 else 0xB000 + (y-102)*40 for y in range(144)]
        expected += [0x0800 + y*40 if y < 51 else 0x1000 + (y-51)*40 for y in range(144)]
        expected += [0xC000 + y*40 if y < 102 else 0xD800 + (y-102)*40 for y in range(144)]
        assert addresses == expected, 'Row-address table was overwritten or generated incorrectly'
    print('[PASS] Atari800: three display lists, 432 row addresses and eight full-screen views')


def read_byte(output, address):
    match = re.search(rf'^{address:04X}: ([0-9A-F]{{2}})\b', output, re.M)
    assert match, f'No monitor result for ${address:04X}'
    return int(match[1], 16)


def check_transition(tmp):
    # One tick chooses the wave, the next ones walk there byte by byte.
    cmds = initial_commands() + [change('WAVETIMER', [0]), 'cont', change('SCROLLX', [VIEW_OFS[1] + 1]),
                                'cont', f'm {sym("WAVENUM"):04x} l1',
                                f'm {sym("SCROLLX"):04x} l1']
    output = run(cmds)
    assert read_byte(output, sym('WAVENUM')) == 2
    assert read_byte(output, sym('SCROLLX')) == VIEW_OFS[1]
    cmds = initial_commands() + [change('WAVETIMER', [0]), change('WAVENUM', [4]), 'cont',
                                change('SCROLLX', [VIEW_OFS[4] + 1]), 'cont',
                                f'm {sym("ZONELEG"):04x} l1', f'm {sym("SCROLLX"):04x} l1',
                                f'write dfe0 e0ff {tmp}/rows']
    output = run(cmds)
    assert read_byte(output, sym('ZONELEG')) == 1
    assert read_byte(output, sym('SCROLLX')) == VIEW_OFS[4]
    table = (tmp / 'rows').read_bytes()
    assert [table[y] + 256 * table[144 + y] for y in range(144)] == row_addresses(VIEW_OFS[4])
    print('[PASS] Atari800: each wave gets its own view, leg 2 included')


def main():
    with tempfile.TemporaryDirectory(prefix='walker-emu-') as name:
        tmp = Path(name)
        check_render(tmp)
        check_transition(tmp)


if __name__ == '__main__':
    main()
