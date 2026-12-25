from benchmark_fps import benchmark
from pathlib import Path
import os,subprocess,sys,shlex
root=Path(__file__).resolve().parents[1]
out=root/'build'/'scenes'
out.mkdir(exist_ok=True)
lib=out/'probe.so'
mac=sys.platform=='darwin'
flags=['-dynamiclib','-undefined','dynamic_lookup'] if mac else ['-shared','-fPIC']
subprocess.run(['cc',*flags,*shlex.split(subprocess.check_output(['sdl2-config','--cflags'],text=True)),str(root/'tests/scene_probe.c'),'-o',str(lib)],check=True)
os.environ['DYLD_INSERT_LIBRARIES' if mac else 'LD_PRELOAD']=str(lib)
for name,base in [('gr8',root),('color',root.parent/'walker-antigravity-audit')]:
    listing=(base/'build/walker.lst').read_text(errors='replace')
    for kind in ('wave4','dense','train'):
        prefix=out/f'{name}-{kind}'
        for f in out.glob(prefix.name+'-*.png'): f.unlink()
        os.environ['SCENE_CAPTURE']=str(prefix)
        benchmark(listing,base/'build/walker.atr',60,'zfire',**{kind:True})
        assert len(list(out.glob(prefix.name+'-*.png')))==9,prefix
