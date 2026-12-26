"""Verify title and victory using a temporary copy of the complete ATR."""
import re,tempfile
from pathlib import Path
import test_emu_renderer as e
def main():
    raw=(e.ROOT/'assets_bin/pictures.bin').read_bytes()
    title=int(re.search(r'^\s*\d+ +([0-9A-F]{4})\s+pict_wait:',e.LISTING,re.M|re.I)[1],16)
    with tempfile.TemporaryDirectory() as d:
        e.MEDIA=Path(d)/'game.atr'
        e.MEDIA.write_bytes((e.ROOT/'build/walker.atr').read_bytes())
        cmds=[f'bpc {title:04x}','cont']
        def capture(n):
            return [f'write a000 afef {d}/{n}a',f'write b000 b68f {d}/{n}b',f'write b800 bbbf {d}/{n}h']
        cmds+=capture(0)+['c 02fc 0c','cont']+capture(2)+['c 02fc 0c']+e.initial_commands()
        cmds+=[e.change('GAMESTATE',[2]),e.change('ZONENUM',[3]),e.change('SCORE',[0x39,0x30]),'c 02fc 0c',f'bpc {title:04x}','cont']
        cmds+=capture(1)+['c 02fc 0c','cont']+capture(3)+['c 02fc 0c',f'bpc {e.INPUT_CALL:04x}','cont','cont',f'm {e.sym("ZONENUM"):04x} l1',f'm {e.sym("GAMESTATE"):04x} l1']
        log=e.run(cmds)
        for i,n in enumerate((0,1,2,2)):         # title, victory, Berlin before both games
            a,b,h=[Path(d,f'{i}{tag}').read_bytes() for tag in 'abh']
            k=n*5888
            assert a==raw[k:k+4080] and b==raw[k+4096:k+5776],(i,log[-1000:])
            assert len(set(h))>2
            (e.ROOT/f'build/panel{i}.bin').write_bytes(h)
        assert e.read_byte(log,e.sym('ZONENUM'))==0 and e.read_byte(log,e.sym('GAMESTATE'))==0
        print('[PASS] ATR title, Berlin picture, forced last-zone clear, victory, Berlin picture again, HUD, restart in Berlin')
if __name__=='__main__':main()
