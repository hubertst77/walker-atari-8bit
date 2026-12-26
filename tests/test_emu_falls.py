"""Drive shots through UpdateGame and verify collapse, landing and all three buffers."""
import re
import tempfile
from pathlib import Path
import test_emu_renderer as e
import gr15

def sequence(root, stomping=False):
    e.MEDIA=root/'walker-test.atr'
    e.LISTING=(root/'walker.lst').read_text(errors='replace')
    e.INPUT_CALL=int(re.search(r'^\s*\d+ +([0-9A-F]{4}) +[^\n]*?\bjsr UPDATEINPUT\b',e.LISTING,re.M)[1],16)
    state={'GAMESTATE':[0],'WAVETIMER':[200],'PENDINGCNT':[0],'WALKDIR':[0,0],
           'adr.SOLACT':[1],'adr.SOLX':[51],'adr.SOLCD':[100],'BODYNO':[0],
           'adr.SNACT':[1],'adr.SNX':[20],'adr.SNY':[68],'adr.SNCD':[100],
           'adr.PSHACT':[1,1,0],'adr.PSHX':[56,24,0],'adr.PSHY':[123,68,0],
           'adr.PSHDX':[0]*6,'adr.PSHDY':[0]*6,'adr.PSHLIFE':[100,100,0]}
    if stomping:state.update({'adr.PSHACT':[0]*3,'adr.SOLX':[112],'WX':[116],'WALKDIR':[255,255]})
    with tempfile.TemporaryDirectory() as d:
        cmds=e.initial_commands()+[e.change(k,v) for k,v in state.items()]+[f'c {e.INPUT_CALL:04x} ea ea ea']
        frames=[]
        for i in range(24):
            addr=['0800 1e87','c000 de8f','a000 b68f'][i%3]
            cmds+=['cont',f'write {addr} {d}/f{i}',f'write 050c 0517 {d}/s{i}',f'write f9c8 fc97 {d}/r{i}']
        log=e.run(cmds)
        for i in range(24):
            buf,st,street=[Path(d,f'{tag}{i}').read_bytes() for tag in 'fsr']
            p,q=[(2040,2048),(4080,6144),(4080,4096)][i%3]
            frames.append((buf[:p]+buf[q:],st,street))
        return frames

def check(rows,x,y,key):
    for j,row in enumerate(key.split()):
        for i,c in enumerate(row):
            if c=='.':continue
            u=x+i
            actual=(rows[(y+j)*40+u//4]>>(6-2*(u%4)))&3
            assert actual==int(c),(u,y+j,actual,c)

if __name__=='__main__':
    data=sequence(e.ROOT/'build')
    for i,(buf,st,street) in enumerate(data):
        if i<8:
            assert st[0]==119 and st[8]==i
            check(buf,52,119,gr15.FALLS[i//2])
        else:
            assert st[0]==0
            check(street,52,6,gr15.BODIES[1])
            check(buf,52,125,gr15.BODIES[1])
        if i>=18:
            assert st[1]==0
            check(buf,20,125,gr15.BODIES[0])
    print('[PASS] ground and airborne deaths, both bodies retained across three display buffers')
    data=sequence(e.ROOT/'build',True)
    check(data[-1][2],108,6,gr15.BODIES[2])
    print('[PASS] tread leaves a separate imprint')
