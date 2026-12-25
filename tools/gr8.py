"""Pack one bit per screen pixel. Keep original hitboxes and animation cadence."""
from pathlib import Path
import re
from PIL import Image, ImageFilter, ImageDraw
root=Path(__file__).resolve().parents[1]
src=(root/'art/base.inc').read_text().replace('tools/export_stage1_inc.py','tools/gr8.py')
src=re.sub(r'(\d+) px wide',lambda m:str(2*int(m[1]))+' px wide',src)
pat=r'\b(BG_BERLIN_DATA|SPR_\w+_[DM]):\s*array[^=]*=\s*\((.*?)\);'
# Extend the three original explosion slots with three more of equal size.
for suffix in 'DM':
    block=re.search(r'SPR_EXP_2_'+suffix+r':[^;]*;',src)[0]
    src=src.replace(block,block+''.join('\n  '+block.replace('EXP_2_',f'EXP_{i}_') for i in range(3,6)))
assets={k:bytes(int(v,16) for v in re.findall(r'\$([0-9A-Fa-f]{2})',s)) for k,s in re.findall(pat,src,re.S)}
for n,letter in enumerate('ab'):
    im=Image.open(root/f'art/berlin-route{"2" if n else ""}-mono.png').convert('L')
    # Faint factory roofs, gutted apartment blocks and piles of masonry.
    # Sparse detail in the flight corridor; horizontal gaps at firing windows.
    import random
    rng=random.Random(44+n)
    bg=Image.new('1',(512,80))
    p=ImageDraw.Draw(bg)
    masonry=im.resize((512,80),Image.Resampling.LANCZOS)
    for x in range(-12,512,32):
        top=rng.choice([14,18,24,28,33,40,44])
        if rng.randrange(3)==0:
            p.line((x+4,top,x+5,top-12,x+9,top-12,x+10,top),1)
            p.line((x+4,top-10,x+10,top-10),1)
        p.line((x,68,x,top,x+9,top,x+12,top+3,x+15,top+3,x+15,top+7,x+23,top+7,x+23,top+5,x+30,top+5,x+30,66),1)
        p.line((x+2,top+2,x+7,top+2),1)
        p.line((x+28,top+10,x+28,top+18),1)
        for floor in range(28,66,14):
            if floor<top+6: continue
            p.line((x+1,floor+11,x+20,floor+11),1)
            for w in range(x+4,x+26,8):
                if rng.randrange(4)==0: continue
                p.line((w,floor+6,w,floor,w+4,floor),1)
                if rng.randrange(2): p.line((w+4,floor+2,w+4,floor+6),1)
                p.line((w-1,floor+7,w+5,floor+7),1)
    for x in range(512):
        peak=rng.randrange(59,69)
        for y in range(peak,75):
            if y>=66: bg.putpixel((x,y),0)
            if masonry.getpixel((x,y))>85 and (x+2*y)%5==0: bg.putpixel((x,y),1)
    for x in range(0,512,8):
        y=rng.randrange(65,74)
        p.line((x,y,x+2,y-2,x+6,y-2),1)
    # Keep an empty band behind the top of the moving turret.
    p.rectangle((0,63,511,79),fill=0)
    for x in range(0,512,10):
        y=rng.randrange(59,63)
        p.line((x,y,x+2,y-2,x+6,y-2),1)
    # Recesses for sniper windows in the four fixed views.
    for wave in range(4):
        for x,y in [(88+96*wave,50 if wave%2==0 else 36)]+([(152+64*wave,50)] if wave>=2 else []):
            p.rectangle((x-3,y-10,x+18,y+6),fill=0)
            p.line((x-2,y-7,x-2,y+5,x+17,y+5,x+17,y-7),1)
    (root/f'assets_bin/berlin_{letter}_strip.bin').write_bytes(bg.tobytes())
    if not n: assets['BG_BERLIN_DATA']=bg.tobytes()

def shapes(name,w,h):
    im=Image.new('1',(w,h))
    p=ImageDraw.Draw(im)
    def line(*v): p.line(v,1)
    def box(*v): p.rectangle(v,outline=1)
    def bar(*v): p.rectangle(v,fill=1)
    def hole(*v): p.rectangle(v,fill=0)
    def wheels(xs):
        for x in xs:
            p.ellipse((x-2,h-5,x+2,h-1),fill=1)
            hole(x-1,h-3,x+1,h-3)
    if name.startswith('WALKER'):
        # Leftward cycle, 4 pixels of travel per tick. The loaded foot
        # moves backwards in body space. The other rises heel-first.
        def legs(d, phase, dy):
            ankle=[(15,47),(19,47),(23,47),(27,47),(31,47),(32,44),(25,41),(17,43)]
            knees=[(28,32),(30,33),(32,34),(34,34),(36,33),(34,31),(30,30),(26,31)]
            for near in (0,1):
                f=(phase+(0 if near else 4))%8
                ax,ay=ankle[f]
                kx,ky=knees[f]
                if phase<0:
                    ax,ay,kx,ky=(15,47,28,34) if near else (34,47,38,33)
                # Every other step the byte-aligned body advances 8 px.
                # Compensate the planted shoe by 4 px on odd phases.
                if phase>=0 and phase%2: ax+=4
                if not near: ax+=2
                hx=21 if near else 31
                # Pneumatic piston, armoured knee, articulated shin and shoe.
                def rod(x,y,u,v,width):
                    for w,c in [(width+2,0),(width,1),(width-2,0)]:
                        d.line((x,y+dy,u,v+dy),fill=c,width=w)
                rod(hx,24,kx,ky,7 if near else 5)
                rod(kx,ky,ax,ay-3,5)
                if not near:
                    d.line((hx,24+dy,kx,ky+dy,ax,ay-3+dy),fill=1,width=2)
                if near:
                    d.line((hx-2,24+dy,kx-5,ky+dy,ax-3,ay-4+dy),fill=1)
                    d.line((kx,ky+dy,ax,ay-3+dy),fill=1)
                d.ellipse((kx-4,ky-3+dy,kx+3,ky+3+dy),outline=1,fill=0)
                d.rectangle((kx-2,ky-1+dy,kx,ky+1+dy),fill=1 if near else 0)
                if not near: d.point((kx,ky+dy),fill=1)
                y=ay+dy
                d.polygon([(ax-10,y),(ax-7,y-3),(ax-3,y-3),(ax-2,y-5),(ax+2,y-5),(ax+5,y)],fill=0,outline=1)
                if near: d.line((ax-6,y-2,ax+1,y-2),fill=1)
        n=int(name[-1])
        if n:
            # Store two 24-line poses per original 48-line data block.
            for j in (0,1):
                half=Image.new('1',(48,24))
                legs(ImageDraw.Draw(half),2*(n-1)+j,-24)
                im.paste(half,(0,j*24))
            return im
        legs(p,-1,0)
        # Cockpit, sloped armour, radiator, two radio masts, gun pivot.
        p.polygon([(3,16),(8,9),(16,6),(32,6),(38,10),(38,19),(31,22),(11,22),(3,19)],fill=0,outline=1)
        bar(17,23,32,24);hole(22,23,26,23)
        line(6,15,10,10,16,8,31,8,35,11)
        p.polygon([(9,14),(13,10),(24,10),(21,14)],fill=1)
        p.line((15,14,17,10),0)
        line(5,17,12,17);line(7,19,12,19)
        p.ellipse((14,15,22,21),outline=1,fill=0);bar(17,17,19,19)
        line(24,16,26,10,33,10,35,13,35,18,31,20,24,20)
        for x in (26,29,32):line(x,13,x-1,17)
        box(39,11,44,19);bar(40,12,43,13);bar(40,16,43,16)
        line(34,6,36,6,36,1);line(39,9,39,4);bar(20,4,27,5)
    elif name.startswith('EXP'):
        # Ignition, flare, expanding rim and falling fragments.
        n=int(name[-1])
        if n==0:
            bar(9,4,14,7);line(5,6,18,6);line(12,1,12,10)
        elif n==1:
            p.polygon([(1,2),(9,4),(8,0),(12,3),(16,0),(15,4),(22,2),(17,6),(23,8),(15,8),(17,11),(11,9),(5,11),(7,8),(0,7),(6,5)],fill=1)
        elif n==2:
            for x,y,r in [(6,6,4),(12,4,4),(17,6,4),(11,8,3)]:p.ellipse((x-r,y-r,x+r,y+r),fill=1)
            hole(8,5,14,7);hole(11,4,12,8)
        elif n==3:
            for x,y,r in [(4,6,3),(9,4,4),(15,4,3),(19,7,3),(12,9,2)]:
                p.ellipse((x-r,y-r,x+r,y+r),outline=1)
            hole(7,6,15,9)
        elif n==4:
            line(0,5,3,3,6,3);line(8,2,11,0,14,1);line(17,3,20,3,22,5)
            bar(4,8,6,9);line(16,9,19,8);line(11,10,12,10)
        else:
            for x,y in [(1,7),(5,3),(10,1),(16,2),(21,5),(18,10),(7,9)]:line(x,y,x+1,y)
    elif name.startswith('SOL'):
        rows=['.....####.......','....######......','.....###........','...##.##....#...','..###########.##','..##.####.#.....','.....###........']
        rows+=['....##.##.......','...##...##......','..###....###....'] if name!='SOL_1' else ['.....###........','....#.##........','...##.###.......']
        for y,r in enumerate(rows):
            for x,ch in enumerate(r):
                if ch=='#': im.putpixel((x,y),1)
        if 'FLIP' in name: im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    elif name=='TANK':
        bar(9,0,13,0);bar(6,1,18,3);hole(9,2,11,2);line(18,2,31,2);line(30,1,30,3)
        bar(4,4,22,4);bar(2,5,25,6);hole(6,6,16,6)
        line(1,7,27,7,24,11,4,11,1,7)
        for x in range(5,25,4):bar(x,9,x+1,9)
    elif name=='TRUCK':
        box(0,0,29,8);line(1,1,28,1)
        for x in range(4,28,6):line(x,2,x,6)
        bar(31,1,39,7);hole(34,2,38,4);bar(40,5,45,7);line(0,8,47,8)
        wheels([6,13,38])
    elif name=='CAR':
        line(1,3,23,3,26,6,37,6,37,9,1,9,1,3)
        bar(4,1,17,2);line(16,1,32,1);bar(31,0,32,2)
        bar(3,5,21,6);hole(6,5,9,6);hole(13,5,16,6)
        for x in range(24,36,3):line(x,7,x,8)
        line(0,10,39,10);wheels([5,12,26,33])
    elif name.startswith('BOMBER'):
        p.polygon([(0,1),(5,1),(9,5),(21,5),(15,0),(22,0),(33,4),(43,4),(46,2),(50,3),(55,6),(52,8),(33,8),(25,11),(18,11),(22,8),(2,6)],fill=1)
        hole(43,5,50,5);hole(10,6,26,6)
        for x in (23,31):
            bar(x,2,x+3,3);line(x+4,int(name[-1]),x+4,4)
        line(1,0,1,5)
    elif name.startswith('HELI'):
        line(3,0,30,0);line(17,1,17,3);bar(12,3,24,8)
        bar(23,5,27,8);hole(21,4,24,6);hole(14,5,17,6)
        line(0,2,4,5,15,5);line(1,1,1,6)
        line(14,9,14,10);line(23,9,23,10);line(10,11,26,11,28,10)
        if name.endswith('1'): hole(3,0,7,0)
    elif name.startswith('PARA'):
        p.pieslice((0,0,15,9),180,360,fill=1)
        for x in (1,5,10,14):line(x,4,7,9)
        hole(4,3,5,4);hole(10,3,11,4);bar(6,7,9,10);line(5,11,7,10,10,11)
    elif name=='MINE':
        line(0,4,3,2,12,2,15,4);bar(5,3,10,4);line(7,0,7,1)
    elif name.startswith('PLANE'):
        p.polygon([(0,0),(4,0),(8,3),(18,3),(12,0),(18,0),(26,3),(36,3),(39,4),(36,5),(26,5),(18,7),(12,7),(18,5),(4,5)],fill=1)
        hole(29,3,32,3);line(38,1,38,6)
        if name.endswith('1'): hole(38,1,38,2)
    else: return None
    return im

for key,data in list(assets.items()):
    if not key.endswith('_D'): continue
    name=key[4:-2]
    w=8*int(re.search(r'\b'+name.split('_')[0]+r'_WB\s*=\s*(\d+)',src)[1])
    h=len(data)*8//w
    maskkey=key[:-1]+'M'
    im=shapes(name,w,h)
    if im is None:
        im=Image.new('1',(w,h))
        for i,b in enumerate(data):
            for j in range(4):
                v=b>>(6-2*j)&3
                x,y=i*8%w+2*j,i*8//w
                if v>=2:
                    im.putpixel((x,y),1)
                    if v==3 or (x//2+y)%3: im.putpixel((x+1,y),1)
    # Opaque 1-pixel keyline around sprites against the skyline.
    expanded=im.convert('L').point(lambda v:255 if v else 0).filter(ImageFilter.MaxFilter(3)).convert('1')
    if name.startswith('WALKER_') and name!='WALKER_0':
        # Keep each pose's outline inside its own half.
        for top in (0,24):
            part=im.crop((0,top,w,top+24)).convert('L').point(lambda v:255 if v else 0)
            expanded.paste(part.filter(ImageFilter.MaxFilter(3)).convert('1'),(0,top))
    assets[key]=im.tobytes()
    assets[maskkey]=bytes(255-v for v in expanded.tobytes())
def emit(m):
    a=assets[m[1]]
    assert len(a)==len(re.findall(r'\$[0-9A-Fa-f]{2}',m[2]))
    lines=[', '.join(f'${v:02X}' for v in a[i:i+16]) for i in range(0,len(a),16)]
    return m[0].split('(')[0]+'(\n    '+',\n    '.join(lines)+'\n  );'
(root/'src/generated/stage1_assets.inc').write_text(re.sub(pat,emit,src,flags=re.S))
