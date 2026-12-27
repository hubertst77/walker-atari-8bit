"""Walidacja gr15.37 w pamięci. --bin porównuje wynik z lokalnym campaign.bin."""
import ast
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / 'tools'))
import gr15 as g

S = ast.literal_eval((HERE / 'codex_sprites.py').read_text().split('S = ', 1)[1])
sizes = dict(BOSS_DOZER=(48,32), BOSS_CARRIER=(40,36), BOSS_SHIP=(48,32))
for i in range(4):
    suffix = f'_{i}' if i else ''
    sizes[f'HELI_{i}'] = sizes[f'HELI_B_{i}'] = sizes['TANK'+suffix] = (16,12)
    sizes['TANK_FIRE'+suffix] = (16,6)
    sizes['TANK_TRACKS'+suffix] = (16,3)
    if i < 3:
        sizes[f'TRAIN_{i}'] = (20,24)
assert sizes.keys() == S.keys()
for name, (w,h) in sizes.items():
    rows = S[name].splitlines()
    assert len(rows) == h and all(len(r) == w and set(r) <= set('.0123') for r in rows), name
    if name.startswith('TRAIN') or name in ('BOSS_DOZER','BOSS_CARRIER'):
        assert '3' not in ''.join(rows[-14:]), name
    if name.startswith('TANK_TRACKS'):
        assert rows != S[name.replace('_TRACKS','')].splitlines()[-3:]
    if name.startswith('HELI_B'):
        other = S[name.replace('_B','')].splitlines()
        assert rows != other and rows[2:] == other[2:]
g.CODEX.update(S)
g.TRAIN[:] = [S[f'TRAIN_{i}'] for i in range(3)]
g.HAND['TANK'] = S['TANK']
original = g.sprites

def preview():
    sprites = original()
    for i, key in enumerate(('HELI_0','HELI_B_0')):
        name = f'HELI_{i}'
        sprites[name], solid = g.by_hand(S[key])
        g.SOLID[name] = g.SOLID[f'helicopter-v2/0{2*i}.png'] = solid
    return sprites

g.sprites = preview
blocks = [g.zone_blob(i) for i in range(4)]
assert all(len(b) == 13056 for b in blocks)
if '--bin' in sys.argv:
    data = (ROOT / 'assets_bin/campaign.bin').read_bytes()
    assert len(data) == 52224
    for i,b in enumerate(blocks):
        zone = data[13056*i:13056*(i+1)]
        assert zone[71:127] == b[71:127] and zone[45*256:] == b[45*256:], i
    assert (ROOT / 'assets_bin/train.bin').read_bytes() == g.train_cars()
    print('OK: campaign.bin i train.bin')
print('OK: 26 rysunków, maski, błyski, gąsienice, PMG, 4 × 13056 B')
