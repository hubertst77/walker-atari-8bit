"""Run before integrating into gr15.37. Works on in-memory data only."""
import ast
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parents[2] / 'tools'))
import gr15 as g

S = ast.literal_eval((here / 'codex_sprites.py').read_text().split('S = ', 1)[1])
sizes = {'DRONE': (16, 7), 'DRONE_CHARGE': (16, 7), 'TRUCK_3': (24, 12),
         'TRUCK_WHEELS_3': (24, 3)}
for group, count, size in [('EXPLOSION',6,(12,12)), ('ENERGY',6,(12,12)),
                           ('LOCK',2,(8,9)), ('JET',2,(8,8)),
                           ('ORB',2,(8,6)), ('BEAM',2,(4,4))]:
    sizes.update({f'{group}_{i}': size for i in range(count)})
assert S.keys() == sizes.keys()
for name, (w,h) in sizes.items():
    rows = S[name].splitlines()
    assert len(rows)==h and all(len(r)==w and set(r)<=set('.0123') for r in rows), name
    if name.startswith('LOCK'):
        assert set(S[name])<=set('.3\n') and rows[4][3]=='3'
        assert all(r[-1]=='.' for r in rows)
    else:
        q, solid = g.by_hand(S[name])
        assert g.pack(q).size == w*h//4
        if name.startswith(('EXPLOSION','ENERGY')):
            mask = g.keyline(q) if int(name[-1])<3 else q>0
            assert g.pack(g.np.where(mask,0,3)).size == 36
assert (g.by_hand(S['DRONE'])[1] == g.by_hand(S['DRONE_CHARGE'])[1]).all()
base = [g.zone_blob(i) for i in range(4)]
g.CODEX.update({k:v for k,v in S.items() if k.startswith(('EXPLOSION','TRUCK'))})
for i in range(4):
    if i == 3:
        g.DRONE = S['DRONE']
    blob = g.zone_blob(i)
    assert len(blob)==len(base[i])==13056
    assert (blob==base[i]) == (i!=3)
    assert blob[:-768]==base[i][:-768]
print('OK', len(S), 'sprites, 4 zone blocks')
