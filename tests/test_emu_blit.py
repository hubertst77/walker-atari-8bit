"""Compare the unrolled 6502 masked blitter with bytewise compositing."""
from pathlib import Path
import re
import tempfile
from test_emu_renderer import INPUT_CALL, LISTING, change, run, sym


def main():
    loc = re.search(r'^\s*\d+ +([0-9A-F]{4})\s+\.local\s+BLITMASKED\b', LISTING, re.M)
    entry = int(loc[1], 16)
    section = LISTING[loc.end():].split('.endl', 1)[0]
    params = {k:int(re.search(rf'^\s*\d+\s*= ([0-9A-F]{{4}})\s+{k}\s*=', section, re.M)[1], 16)
              for k in ('XBYTE','TOPY','WB','H','DATAPTR','MASKPTR')}
    cases = [(buf, x, y, w, h) for buf in (0, 1, 2)
             for x, y, w, h in ([(22,81,6,48), (34,81,6,48), (39,81,6,48),
                                  (37,140,6,48)] +
                                 [(10, 47 if buf == 1 else 98, w, 10) for w in range(1,8)])]
    with tempfile.TemporaryDirectory(prefix='walker-blit-') as name:
        tmp = Path(name)
        commands = [f'bpc {INPUT_CALL:04x}', 'cont', f'write 0000 97ff {tmp}/ref',
                    f'c 1f68 20 {entry & 255:02x} {entry >> 8:02x} ea', 'bpc 1f6b']
        data, mask = [sym('adr.BG_BERLIN_DATA') + n for n in (0, 1000)]   # any bytes will do
        for i, (buf, x, y, w, h) in enumerate(cases):
            region = ('a000 b68f', '0800 1e87', 'c000 de8f')[buf]
            commands += [f'f {region} 96', change('CURBUF',[buf]),
                         change('BUFOFF',list((144*buf).to_bytes(2,'little'))), change('DIRTYOFF',[28*buf]),
                         change('adr.DIRTYCNT',[0,0,0])]
            for key, val in zip(params, (x, y, w, h, data, mask)):
                commands.append(f'c {params[key]:04x} {val & 255:02x}' +
                                (f' {val >> 8:02x}' if key.endswith('PTR') else ''))
            commands += ['g 1f68','cont',f'write {region} {tmp}/{i}']
        run(commands)
        ref = (tmp/'ref').read_bytes()
        for i, (buf, x, y, w, h) in enumerate(cases):
            got = (tmp/str(i)).read_bytes()
            expected = bytearray([0x96]*len(got))
            for row in range(y, min(144, y+h)):
                gap = (8 if row >= 51 else 0) if buf == 1 else ((16, 0, 0x810)[buf] if row >= 102 else 0)
                for col in range(x, min(40, x+w)):
                    n = (row-y)*w + col-x
                    expected[40*row+gap+col] = (0x96 & ref[mask+n]) | ref[data+n]
            assert got == expected, cases[i]
    print(f'[PASS] Atari800 masked blits: {len(cases)} cases, clipping, splits and Y rollover')


if __name__ == '__main__':
    main()
