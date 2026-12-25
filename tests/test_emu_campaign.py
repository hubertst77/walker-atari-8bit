#!/usr/bin/env python3
"""Advance the real game through all waves, clearing active enemies in RAM.

This exercises progression and the deferred queue, not aiming or combat skill.
"""
from pathlib import Path
import re
import tempfile
from test_emu_renderer import INPUT_CALL, LISTING, ROOT, VIEW_OFS, change, read_byte, row_addresses, run, sym


def entry(name):
    m = re.search(rf'^[ \t]*\d+ +([0-9A-F]{{4}})\s+\.local\s+{name}\b', LISTING, re.M)
    assert m, name
    return int(m[1], 16)


def addr(value):
    return [value & 255, value >> 8]


def main():
    # The hook lives in the unused tail of $1F00; do not touch the dirty list.
    start = 0x1F68
    code = [0xAD, *addr(sym('GAMESTATE')), 0xC9, 2, 0xD0, 1, 0xEA]
    breakpoint = start + len(code) - 1
    code += [0xEE, 0xF8, 0x1F, 0xD0, 3, 0xEE, 0xF9, 0x1F, 0x8A, 0x48, 0xA9, 0]

    def clear_indexed(count, *names):
        code.extend([0xA2, count - 1])  # LDX #count-1
        begin = len(code)
        for name in names:
            code.extend([0x9D, *addr(sym(name))])  # STA array,X
        code.append(0xCA)  # DEX
        offset = begin - (len(code) + 2)
        assert -128 <= offset < 0
        code.extend([0x10, offset & 255])  # BPL loop

    clear_indexed(6, 'adr.SOLACT')
    clear_indexed(5, 'adr.CARHP')
    clear_indexed(3, 'adr.PARAACT', 'adr.BOMBACT')
    clear_indexed(2, 'adr.TANKACT', 'adr.SNACT')
    for name in ('HELIACT','CLIMBERACT','BOMBTIMER','BOMBERACT','PLANEACT','TRUCKACT','TOWERACT'):
        code += [0x8D, *addr(sym(name))]  # STA absolute
    code += [0x68, 0xAA, 0x4C, *addr(entry('UPDATEINPUT'))]  # PLA; TAX; JMP
    assert start + len(code) <= 0x1FF8, 'Campaign hook overlaps its counter'

    with tempfile.TemporaryDirectory(prefix='walker-campaign-') as name:
        tmp = Path(name)
        commands = [f'bpc {INPUT_CALL:04x}', 'cont', 'c 1ff8 00 00']
        commands += [f'c {start+i:04x} ' + ' '.join(f'{v:02x}' for v in code[i:i+16])
                     for i in range(0, len(code), 16)]
        commands += [f'c {INPUT_CALL:04x} 20 68 1f', f'bpc {breakpoint:04x}', 'cont',
                    f'm {sym("GAMESTATE"):04x} l1', f'm {sym("ZONELEG"):04x} l1',
                    f'm {sym("WAVENUM"):04x} l1', f'm {sym("PENDINGCNT"):04x} l1',
                    'm 1ff8 l1', f'write dfe0 e0ff {tmp}/rows.bin']
        output = run(commands)
        assert read_byte(output, sym('GAMESTATE')) == 2, 'Did not reach STAGE 1 CLEAR'
        assert read_byte(output, sym('ZONELEG')) == 1 and read_byte(output, sym('WAVENUM')) == 4
        assert read_byte(output, sym('PENDINGCNT')) == 0, 'Stage ended with enemies still queued'
        rows = (tmp/'rows.bin').read_bytes()
        assert [rows[y] + 256*rows[144+y] for y in range(144)] == row_addresses(VIEW_OFS[7])
        m = re.search(r'^1FF8: ([0-9A-F]{2}) ([0-9A-F]{2})', output, re.M)
        assert m
        frames = int(m[1], 16) + 256*int(m[2], 16)
        assert 100 < frames < 2000, f'Unexpected campaign duration: {frames} frames'
        print(f'[PASS] Atari800 campaign: all 8 waves, all views and train cleared in {frames} forced-clear frames')


if __name__ == '__main__':
    main()
