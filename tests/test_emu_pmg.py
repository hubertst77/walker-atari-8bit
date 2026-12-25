"""Verify the walker players, enemy missiles and raster brightness."""
from pathlib import Path
from tempfile import TemporaryDirectory
from PIL import Image
from test_emu_renderer import INPUT_CALL, ROOT, change, initial_commands, run, sym

# PMG is painted at the flip of the frame it belongs to, hence three loops.
players = (ROOT / 'assets_bin/high_ram.bin').read_bytes()
tilted = players[6808:7024]
assert len(tilted) == 216
heads = set()
with TemporaryDirectory() as name:
    for frame, (cx, cy) in [(f, a) for f in range(8) for a in ((80, 124), (10, 99), (60, 60), (118, 20))]:
        # WALKDIR stays held because the input call is skipped.
        commands = initial_commands() + [change('GAMESTATE', [0]), change('WAVETIMER', [250]),
            change('WX', [120]), change('WALKDIR', [255, 255]), change('WALKERFRAME', [frame]),
            change('CX', [cx]), change('CY', [cy]),
            f'c {INPUT_CALL:04x} ea ea ea', 'cont', 'cont', 'cont',
            f'write 9d00 9fff {name}/p', f'write 0000 97ff {name}/v']
        run(commands)
        shown, var = Path(name, 'p').read_bytes(), Path(name, 'v').read_bytes()
        pose, drop = var[sym('OLDPOSE')], var[sym('OLDDROP')]
        head = var[sym('OLDHEAD')]
        heads.add(head)
        cab = players[:72] if head == 0 else tilted[72 * head - 72:72 * head]
        assert 1 <= pose <= 8 and drop == ((pose - 1) & 2) >> 1, (pose, drop)
        for c in range(3):
            want = bytearray(256)
            want[113 + drop:137] = cab[24 * c:24 * c + 24 - drop]
            want[137:161] = players[72 + 72 * pose + 24 * c:72 + 72 * pose + 24 * c + 24]
            assert shown[256 * c:256 * c + 256] == want, f'player {c + 1}, pose {pose}'
assert heads == {0, 1, 2, 3}, heads
print('[PASS] P1..P3 hold the drawn walker pose: eight strides, four head angles')
for media in ('atr', 'xex'):
    im = Image.open(ROOT / f'build/headless-{media}-000.png').convert('RGB')
    assert im.size == (336, 240)
    seen = {c for _, c in im.crop((8, 24, 328, 168)).getcolors(4096)}
    blue = [c for c in seen if c[2] > c[0] + 60]
    green = {c for _, c in im.crop((8, 140, 328, 153)).getcolors(4096) if c[1] > c[0] + 40 and c[1] > c[2] + 40}
    leafy = lambda box: sum(n for n, c in im.crop(box).getcolors(4096) if c[1] > c[0] + 40 and c[1] > c[2] + 40)
    sniper, wall = leafy((8, 24, 328, 104)), leafy((8, 104, 328, 138))
    assert blue and green and 20 <= sniper <= 160 and not wall, (blue, green, sniper, wall)
    print(f'[PASS] {media}: blue walker, green soldiers on the street and one green sniper')

# Four missiles can share the same DMA byte. Move some, retire the
# others and make sure no bits from the previous frame survive.
with TemporaryDirectory() as name:
    tmp=Path(name)
    commands=initial_commands()+[change('GAMESTATE', [3]), change('OVERTIMER', [255]), change('adr.ESHX',[12,50,80,138])]
    shots=[(62,62,62,62),(61,62,63,64),(0,63,0,62),(0,0,0,0)]
    for i,ys in enumerate(shots):
        commands += [change('adr.ESHACT',[int(y!=0) for y in ys]),change('adr.ESHY',ys),
                     'cont','cont','cont',f'write 9b00 9bff {tmp}/{i}']
    run(commands)
    for i,ys in enumerate(shots):
        expected=bytearray(256)
        for channel,y in enumerate(ys):
            if y:
                for line in range(y+31,y+34):
                    expected[line] |= 3 << (channel*2)
        assert (tmp/str(i)).read_bytes()==expected,ys
    print('[PASS] M0..M3 shared scanlines, crossing, selective and full cleanup')
