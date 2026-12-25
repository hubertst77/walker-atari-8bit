#!/usr/bin/env python3
"""One player shot may hit only one of several overlapping targets."""
from test_emu_renderer import INPUT_CALL, change, initial_commands, run, sym
import re

CASES = {
    # shot x, y, array holding the evidence, expected sum after one hit, setup
    'soldiers': (55, 123, 'adr.SOLACT', 6, 5, {'adr.SOLACT': [1]*6, 'adr.SOLX': [50]*6, 'adr.SOLCD': [100]*6}),
    'snipers': (48, 68, 'adr.SNACT', 2, 1, {'adr.SNACT': [1]*2, 'adr.SNX': [44]*2, 'adr.SNY': [68]*2, 'adr.SNCD': [100]*2}),
    'paratroopers': (54, 57, 'adr.PARAACT', 3, 2, {'adr.PARAACT': [1]*3, 'adr.PARAX': [50]*3, 'adr.PARAY': [50]*3}),
    'tanks': (29, 122, 'adr.TANKHP', 2, 5, {'adr.TANKACT': [1]*2, 'adr.TANKX': [20]*2, 'adr.TANKHP': [3]*2, 'adr.TANKCD': [100]*2}),
    'mines': (44, 122, 'adr.MINEACT', 3, 2, {'adr.MINEACT': [1]*3, 'adr.MINEX': [40]*3}),
}


def main():
    for name, (x, y, evidence, n, want, fields) in CASES.items():
        setup = {'WAVETIMER': [20], 'GAMESTATE': [0], 'WALKDIR': [0, 0],
                 'adr.PSHACT': [1, 0, 0], 'adr.PSHX': [x, 0, 0], 'adr.PSHY': [y, 0, 0],
                 'adr.PSHDX': [0]*6, 'adr.PSHDY': [0]*6, 'adr.PSHLIFE': [100, 0, 0], **fields}
        out = run(initial_commands() + [change(k, v) for k, v in setup.items()] +
                  [f'c {INPUT_CALL:04x} ea ea ea', 'cont', f'm {sym(evidence):04x} l1'])
        m = re.search(rf'^{sym(evidence):04X}: ((?:[0-9A-F]{{2}} ){{{n}}})', out, re.M)
        assert m, out[-800:]
        total = sum(int(v, 16) for v in m[1].split())
        assert total == want, f'{name}: one shot left {total}, expected {want}'
        print(f'[PASS] Atari800 single hit: {name}')


if __name__ == '__main__':
    main()
