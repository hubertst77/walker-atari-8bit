"""Bundle all unmodified Atari800 captures in a portable comparison page."""
from pathlib import Path
from base64 import b64encode
from PIL import Image
import re,sys
previous="--previous" in sys.argv
root=Path(__file__).resolve().parents[1]/'build'
page=['''<!doctype html><html lang="pl"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Walker • ANTIC E / GR.8</title>
<style>
*{box-sizing:border-box}body{margin:0 auto;background:#131416;color:#eee;font:16px/1.5 system-ui;padding:3vw;max-width:1450px}
header{color:#f5bf7c;font:bold 13px monospace;letter-spacing:2px}h1{font-size:clamp(26px,4vw,48px);margin:8px 0}
p{color:#c4c6cc;margin:4px 0 20px}a{color:#f5bf7c;margin-right:20px}section{margin:30px 0 42px;border-top:1px solid #494950}
input{position:absolute;opacity:0}label{cursor:pointer;display:inline-block;padding:6px 12px;background:#282c32;margin:0 3px 6px 0;border-radius:4px}
input:checked+label{background:#ffcb86;color:#101114}input:focus-visible+label{outline:2px solid white}
article{display:none;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}
figure{margin:0}figcaption{display:flex;justify-content:space-between;padding:10px 0;font-weight:600}
b{color:#ffcb86;font-variant-numeric:tabular-nums}img{width:100%;display:block;image-rendering:pixelated}
@media(max-width:750px){article{grid-template-columns:1fr}}
''']
frames=(4,9,15,20,26,34,41,49,56)
for i in frames:
    page.append(f'input.f{i}:checked~article.f{i}{{display:grid}}')
page.append('''</style><header>WALKER / ATARI XL • PAL</header><h1>Porównanie obrazu w walce</h1>
<p>Wybierz numer próbki, aby zobaczyć obie wersje w tym samym fragmencie walki. Oryginalne PNG z Atari800 powiększają się bez wygładzania. FPS to średnia z 60 iteracji chodu ze strzałem.</p>
<nav><a href="#wave4">Fala 4</a><a href="#dense">Piechota</a><a href="#train">Pociąg</a></nav>''')
for kind,title,default in [('wave4','Drugi odcinek · fala 4',15),('dense','Piechota i czołg',4),('train','Pociąg pancerny',9)]:
    page.append(f'<section id="{kind}"><h2>{title}</h2>')
    for i in frames:
        checked='checked' if i==default else ''
        page.append(f'<input type="radio" name="{kind}" class="f{i}" id="{kind}{i}" {checked}><label for="{kind}{i}">{i}</label>')
    for n,i in enumerate(frames):
        page.append(f'<article class="f{i}">')
        for tag,label in [('prev','GR.8 · 2') if previous else ('color','ANTIC E · 160 × 144'),('gr8','GR.8 · 3')]:
            path=root/'scenes'/f'{tag}-{kind}-{n:03}.png'
            if tag=='prev': path=root/'gr82'/f'gr8-{kind}-{n:03}.png'
            assert Image.open(path).size==(336,240)
            img=b64encode(path.read_bytes()).decode()
            log=('color' if tag=='color' else 'gr8-atr')+('' if kind=='dense' else '--'+kind)
            if tag=='prev': log='gr82/'+log
            fps=re.search(r'zfire\s+60 frames / \d+ PAL VBL\s+([0-9.]+) FPS',(root/(log+'.log')).read_text())[1].replace('.',',')
            page.append(f'<figure><figcaption>{label}<b>{fps} FPS</b></figcaption><img src="data:image/png;base64,{img}" alt="{title} / {label} / {i}"></figure>')
        page.append('</article>')
    page.append('</section>')
page.append('<p>Próbki według licznika pętli gry. Zapis F10 zależy od fazy odświeżenia emulatora. Fala 4 i pociąg korzystają z tła pierwszego odcinka bez czasu ładowania dysku.</p></html>')
if previous:
    page[0]=page[0].replace('ANTIC E / GR.8','GR.8 · 2 i 3')
    page.insert(-1,'<p>W GR.8.3 zmienił się tor pocisków. Te same polecenia sterowania prowadzą do innych trafień.</p>')
(root/('rozwoj-gr8.html' if previous else 'porownanie.html')).write_text('\n'.join(page))
