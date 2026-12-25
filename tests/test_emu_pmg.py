"""Verify both independent PMG markers, relocation, release and raster brightness."""
from pathlib import Path
from tempfile import TemporaryDirectory
from PIL import Image
from test_emu_renderer import ROOT, change, initial_commands, run

with TemporaryDirectory() as name:
    tmp=Path(name)
    commands=initial_commands()+[change('GAMESTATE', [3]), change('OVERTIMER', [255]), change('adr.SNX',[44,76])]
    states=[(54,68),(68,54),(0,0)]
    for i,ys in enumerate(states):
        commands += [change('adr.SNACT',[int(y!=0) for y in ys]),change('adr.SNY',ys),
                     'cont','cont','cont',f'write 9d00 9eff {tmp}/{i}']
    run(commands)
    for i,ys in enumerate(states):
        expected=bytearray(512)
        for channel,y in enumerate(ys):
            if y:
                off=256*channel+y+21
                expected[off:off+3]=bytes((0x42,0x24,0x18))
        assert (tmp/str(i)).read_bytes()==expected,ys
# PMG is painted at the flip of the frame it belongs to, hence three loops.
for media in ('atr','xex'):
    im=Image.open(ROOT/f'build/headless-{media}-000.png').convert('RGB')
    assert im.size==(336,240)
    def gray(y1,y2):
        return {r for _,(r,g,b) in im.crop((8,y1,328,y2)).getcolors() if r==g==b}
    # Screen starts at y=24. Exclude transition lines, chevrons and HUD.
    road=max(gray(155,166))
    buildings=max(gray(73,79))
    infantry=max(gray(143,152))
    assert 0<road<buildings<infantry,(road,buildings,infantry)
    print(f'[PASS] {media} P1/P2 relocation and cleanup, road/ruins/infantry {road}/{buildings}/{infantry}')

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
