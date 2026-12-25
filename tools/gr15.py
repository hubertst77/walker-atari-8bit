#!/usr/bin/env python3
"""Build ANTIC E (160 px, 4 shades) assets from the art of the HTML version.

Writes src/generated/stage1_assets.inc and assets_bin/high_ram.bin, the block that
InstallKernel copies under the OS ROM: walker players, lower panorama rows, street.
"""
from pathlib import Path
import re
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'art'
HTML = ART / 'html'
VIEW_H, SKY_ROWS, STRIP_WB = 139, 119, 88
LOW_ROWS = 58                    # panorama rows inside the program
STREET_ROWS = 18                 # unique rows 119..136, the rest repeats
VIEWS = (48, 32, 16, 0, 40, 24, 8, 44)  # byte offsets of the eight waves
CC, ROW = 6.0, 466 / 139         # HTML pixels per Atari pixel and scan line


def pack(q):
    q = np.asarray(q)
    return (q[:, 0::4] << 6 | q[:, 1::4] << 4 | q[:, 2::4] << 2 | q[:, 3::4]).astype(np.uint8)


def panorama():
    """352 px of the ruined street, which repeats every 356 px in the original."""
    im = Image.open(ART / 'berlin-route-mono.png').convert('L').crop((100, 0, 452, 192))
    grey = np.asarray(im.resize((352, VIEW_H), Image.BOX)).astype(float)
    q = np.digitize(grey, [34, 102, 175])
    p = np.pad(q, 1, mode='edge')
    left, right, up, down = p[1:-1, :-2], p[1:-1, 2:], p[:-2, 1:-1], p[2:, 1:-1]
    lone = (q != left) & (q != right) & (q != up) & (q != down)
    q = np.where(lone, left, q)
    # Colour 3 is green in the street band; soldiers own it there.
    q[115:] = np.minimum(q[115:], 2)
    return q


def street(q):
    s = q[SKY_ROWS:SKY_ROWS + STREET_ROWS, 160:320].copy()
    s[:12] = np.minimum(s[:12], 1)       # calm asphalt behind soldiers and feet
    return s


def to_cells(im, cols, rows, box, classes, weight):
    """Shrink by weighted vote. Classes map colours to 0 empty, 1.. ; returns class grid."""
    px = np.asarray(im)
    out = np.zeros((rows, cols), int)
    x0, y0, x1, y1 = box
    for r in range(rows):
        for c in range(cols):
            ya, yb = y0 + (y1 - y0) * r / rows, y0 + (y1 - y0) * (r + 1) / rows
            xa, xb = x0 + (x1 - x0) * c / cols, x0 + (x1 - x0) * (c + 1) / cols
            cell = px[int(ya):max(int(ya) + 1, int(np.ceil(yb))), int(xa):max(int(xa) + 1, int(np.ceil(xb)))]
            n = np.array([sum(np.all(cell[..., :3] == col, -1)[cell[..., 3] > 127].sum() for col in cl)
                          for cl in classes], float)
            total = cell.shape[0] * cell.shape[1]
            if n.sum() < total * .45:
                continue
            w = weight * [.55, 1, 1] if r >= rows - 3 else weight   # keep the shoes solid
            out[r, c] = 1 + int(np.argmax(n * w))
    return out


HEADS = (2, 1, 0, 3)   # HTML poses: level, 18 and 36 degrees up, 18 down
OUTLINE, MID, LIGHT = (14, 23, 37), (53, 83, 110), (141, 189, 218)


def walker():
    """Class grids 48x24: 0 empty, 1 outline, 2 blue body, 3 highlight. Idle, then 8 legs."""
    load = lambda f: Image.open(HTML / 'walker-v3' / f).convert('RGBA')
    heads = [load(f'head-{i}.png').resize((192, 113), 0) for i in HEADS]
    frames = [(load('idle.png'), 0, None, False, 0)]
    # Planted shoe relative to the cab, in Atari pixels, for the four phases of a step.
    # The cab moves 4 px on phases 1 and 3, so the shoe goes 0, 4, 4, 8.
    want = (0, 4, 4, 8)
    for i in range(8):
        frames.append((load(f'walk/{i:02d}.png'), (0, 1, 2, 1)[i % 4], want[i % 4] - (i % 4) * 5 * 4 / CC, i % 4 == 0, 0))
    frames += [(load('idle.png'), 0, None, False, k) for k in (1, 2, 3)]
    grids = []
    for im, bob, shift, touchdown, pose in frames:
        canvas = Image.new('RGBA', (320, 200))
        body = im.resize((160, 160), 0)
        if shift is not None:
            # Lean the legs: full shift at the shoe, none at the hip.
            bent = Image.new('RGBA', body.size)
            for y in range(160):
                t = min(max((y - 84) / 60, 0), 1)
                dx = round((shift + 1.2) * CC * t)
                if touchdown and y > 118:
                    # Both shoes are down: hold the rear one where it stood.
                    rear = dx - round(4.2 * CC * min((y - 118) / 24, 1))
                    bent.paste(body.crop((68, y, 160, y + 1)), (68 + rear, y))
                    bent.paste(body.crop((0, y, 68, y + 1)), (dx, y))
                else:
                    bent.paste(body.crop((0, y, 160, y + 1)), (dx, y))
            body = bent
        canvas.alpha_composite(body, (50, 14))
        canvas.alpha_composite(heads[pose], (138 - 96 + 0, int(14 + (24 + bob) * 160 / 68 - 56)))
        grids.append(to_cells(canvas, 24, 48, (54, 170 - 48 * ROW + 2, 207, 172),
                              [[OUTLINE], [MID], [LIGHT]], np.array([.95, 1, 1.35])))
    return grids


def split_walker(g, first_row):
    """Playfield data, playfield mask and the player bitmap (three 8 px columns)."""
    data = np.where(g == 3, 3, 0)
    rows = first_row + np.arange(g.shape[0])[:, None]
    data = np.where((data == 3) & (rows >= 115), 2, data)
    mask = np.where(g > 0, 0, 3)
    bits = (g == 2)
    players = np.packbits(bits, axis=1)
    return pack(data), pack(mask), players


def keyline(q):
    solid = Image.fromarray(((q > 0) * 255).astype(np.uint8))
    return np.asarray(solid.filter(ImageFilter.MaxFilter(3))) > 0


SOLID = {}
FILES = {'TANK': 'tank/00.png', 'TRUCK': 'truck/00.png', 'CAR': 'train/freight.png', 'TOWER': 'tower-v2.png', 'MINE': 'mine-0.png'}


def small(path, cols, rows, slot_cols, slot_rows, colours, dx=0, flip=False, bottom=True, weight=(1, 1, 1.05, 1.25)):
    """HTML enemy at cols x rows inside a sprite slot. colours: callable rgb -> 0..3."""
    im = Image.open(HTML / 'enemies' / path).convert('RGBA')
    im = im.crop(im.getbbox())
    if flip:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    px = np.asarray(im)
    out = np.zeros((slot_rows, slot_cols), int)
    solid = np.zeros(out.shape, bool)
    top = slot_rows - rows if bottom else 0
    for r in range(rows):
        for c in range(cols):
            ya, yb = int(r * im.height / rows), max(int(np.ceil((r + 1) * im.height / rows)), 1)
            xa, xb = int(c * im.width / cols), max(int(np.ceil((c + 1) * im.width / cols)), 1)
            cell = px[ya:yb, xa:xb].reshape(-1, 4)
            on = cell[cell[:, 3] > 127]
            if len(on) * 2 < len(cell):
                continue
            solid[top + r, dx + c] = True
            votes = np.bincount([colours(tuple(int(v) for v in p[:3])) for p in on], minlength=4)
            out[top + r, dx + c] = int(np.argmax(votes * np.array(weight)))
    SOLID[path] = solid
    return out


def sniper_spots(pano):
    """Two darkest window-sized places left of the walker for each view."""
    spots = []
    for ofs in VIEWS:
        found = []
        for sy in (24, 28, 34, 40, 60, 64, 68, 72):     # never across the row 51 split
            for x in range(12, 81, 4):
                box = pano[sy - 6:sy + 5, ofs * 4 + x:ofs * 4 + x + 8]
                around = pano[sy - 9:sy + 8, ofs * 4 + x - 4:ofs * 4 + x + 12]
                found.append((box.sum() * 2 - around.sum() * .35 + abs(sy - 60) * .15, x, sy))
        found.sort()
        first = found[0]
        second = next(f for f in found if abs(f[1] - first[1]) >= 20)
        spots.append((first[1:], second[1:]))
    return spots


def lum(p):
    return .3 * p[0] + .59 * p[1] + .11 * p[2]


def shade(q):
    """Only two greys are left on the street: light and body share the brighter one."""
    return np.minimum(q, 2)


def sprites():
    green = lambda p: 1 if lum(p) < 90 else 3
    # Machines on the street stay grey: colour 3 would be green there.
    line = (2.2, 1.9, 1, 1)      # keep the thin dark seams of the machines
    # Result 0 black, 1 shadow, 2 body, 3 light; see shade().
    street_grey = lambda p: 0 if lum(p) < 55 else 1 if lum(p) < 100 else 2 if lum(p) < 165 else 3
    air = lambda p: 1 if lum(p) < 60 else 2 if lum(p) < 95 else 3
    s = {
        'SOL_0': small('infantry/00.png', 5, 10, 8, 10, green, 1),
        'SOL_1': small('infantry/02.png', 5, 10, 8, 10, green, 1),
        'SOL_FLIP': small('infantry/04.png', 5, 10, 8, 10, green, 1, flip=True),
        'TANK': small('tank/00.png', 16, 12, 16, 12, street_grey, weight=line),
        'HELI_0': small('helicopter-v2/00.png', 16, 12, 16, 12, air, flip=True),
        'HELI_1': small('helicopter-v2/02.png', 16, 12, 16, 12, air, flip=True),
        'BOMBER_0': small('bomber/00.png', 28, 12, 28, 12, air),
        'BOMBER_1': small('bomber/01.png', 28, 12, 28, 12, air),
        'PLANE_0': small('aircraft-v2/00.png', 20, 8, 20, 8, air),
        'PLANE_1': small('aircraft-v2/01.png', 20, 8, 20, 8, air),
        'PARA_0': small('paratrooper/00.png', 8, 12, 8, 12, air),
        'PARA_1': small('paratrooper/02.png', 8, 12, 8, 12, air),
        'MINE': small('mine-0.png', 8, 5, 8, 5, street_grey, weight=line),
        'TRUCK': small('truck/00.png', 24, 12, 24, 12, street_grey, flip=True, weight=line),
        'CAR': small('train/freight.png', 20, 14, 20, 14, street_grey, weight=line),
        'TOWER': small('tower-v2.png', 14, 28, 16, 28, street_grey, 1, weight=line),
        'CRATE': small('supply.png', 8, 12, 8, 12, air),
    }
    # The top of the tower stands above the street band, where colour 3 is white.
    top = s['TOWER'][:14].copy()
    for name in ('TANK', 'TRUCK', 'CAR', 'MINE', 'TOWER'):
        s[name] = shade(s[name])
    s['TOWER'][:14] = top
    return s


def build():
    src = (ART / 'base.inc').read_text().replace('tools/export_stage1_inc.py', 'tools/gr15.py')
    src = re.sub(r'  BG_STRIDE = .*\n  BG_H .*\n', f'  PANO_WB   = {STRIP_WB};   {{ 352 px of panorama }}\n'
                 f'  PANO_ROWS = {SKY_ROWS};\n  PANO_LOW  = {LOW_ROWS};   {{ rows kept in the program, the rest is under the ROM }}\n'
                 f'  STREET_ROWS = {STREET_ROWS};\n@TABLES@', src)
    # One table per blast colour set, six phases of 36 bytes each.
    src = re.sub(r'  SPR_EXP_\d_[DM]:[^;]*;\n?', '', src)
    phases = [explosion(n, 12, 12) for n in range(6)]
    exp = {'SPR_EXPA_D': phases, 'SPR_EXP_D': [np.minimum(q, 2) for q in phases]}
    exp = {k: b''.join(pack(q).tobytes() for q in v) for k, v in exp.items()}
    exp['SPR_EXP_M'] = b''.join(pack(np.where(keyline(q), 0, 3)).tobytes() for q in phases)
    src = src.rstrip() + '\n\n' + ''.join(
        f'  {k}: array[0..{len(v) - 1}] of Byte = (\n    ' + ',\n    '.join(
            ', '.join(f'${b:02X}' for b in v[i:i + 16]) for i in range(0, len(v), 16)) + '\n  );\n\n' for k, v in exp.items())
    pat = r'\b(BG_BERLIN_DATA|SPR_\w+_[DM]):\s*array\[0\.\.\d+\]([^=]*)=\s*\((.*?)\);'
    old = {k: bytes(int(v, 16) for v in re.findall(r'\$([0-9A-Fa-f]{2})', body))
           for k, _, body in re.findall(pat, src, re.S)}
    assets = dict(old)
    pano = panorama()
    strip = pack(pano)[:SKY_ROWS]
    assets['BG_BERLIN_DATA'] = strip[:LOW_ROWS].tobytes()
    spots = sniper_spots(pano)
    table = lambda name, v: f'  {name}: array[0..7] of Byte = ({", ".join(map(str, v))});\n'
    src = src.replace('@TABLES@', table('VIEW_OFS', VIEWS) + ''.join(
        table(f'SNIPER_{"XY"[k]}{i}', [s[i][k] for s in spots]) for i in (0, 1) for k in (0, 1)))
    grids = walker()
    cab, legs, tilt = [], [], {'D': b'', 'M': b'', 'P': b''}
    for n, g in enumerate(grids):
        d, m, p = split_walker(g, 81)
        if n > 8:
            tilt['D'] += d[:24].tobytes()
            tilt['M'] += m[:24].tobytes()
            tilt['P'] += p[:24].T.tobytes()
            continue
        if n == 0:
            assets['SPR_WALKER_0_D'], assets['SPR_WALKER_0_M'] = d.tobytes(), m.tobytes()
            cab.append(p[:24].T.tobytes())
        legs.append(p[24:].T.tobytes())
        if n:
            key = f'SPR_WALKER_{(n - 1) // 2 + 1}_'
            half = (n - 1) % 2
            for suffix, part in (('D', d), ('M', m)):
                buf = bytearray(assets[key + suffix])
                buf[half * 144:half * 144 + 144] = part[24:].tobytes()
                assets[key + suffix] = bytes(buf)
    src = src.rstrip() + '\n\n' + ''.join(
        f'  SPR_TILT_{k}: array[0..{len(v) - 1}] of Byte = (\n    ' + ',\n    '.join(
            ', '.join(f'${b:02X}' for b in v[i:i + 16]) for i in range(0, len(v), 16)) + '\n  );\n\n'
        for k, v in tilt.items())
    assets['SPR_TILT_D'], assets['SPR_TILT_M'] = tilt['D'], tilt['M']
    drawn = sprites()
    for key in list(assets):
        if not key.endswith('_D') or 'WALKER' in key or 'EXP' in key or 'TILT' in key:
            continue
        name = key[4:-2]
        wb = int(re.search(r'\b' + name.split('_')[0] + r'_WB\s*=\s*(\d+)', src)[1])
        raw = np.frombuffer(assets[key], np.uint8).reshape(-1, wb)
        q = np.stack([(raw >> 6 - 2 * i) & 3 for i in range(4)], -1).reshape(raw.shape[0], -1).astype(int)
        if name in drawn:
            assert drawn[name].shape == q.shape, (name, q.shape)
            q = drawn[name]
        assets[key] = pack(q).tobytes()
        body = q + sum(m for f, m in SOLID.items() if name in drawn and FILES.get(name) == f) if name in FILES else q
        assets[key[:-1] + 'M'] = pack(np.where(keyline(body), 0, 3)).tobytes()

    def emit(m):
        data = assets[m[1]]
        lines = [', '.join(f'${v:02X}' for v in data[i:i + 16]) for i in range(0, len(data), 16)]
        return f'{m[1]}: array[0..{len(data) - 1}]{m[2]}= (\n    ' + ',\n    '.join(lines) + '\n  );'
    (ROOT / 'src/generated/stage1_assets.inc').write_text(re.sub(pat, emit, src, flags=re.S))
    players = b''.join(cab + legs)
    assert len(players) == 720
    high = players + strip[LOW_ROWS:].tobytes() + pack(street(pano)).tobytes()
    assert len(high) == 720 + (SKY_ROWS - LOW_ROWS) * STRIP_WB + STREET_ROWS * 40 == 6808
    (ROOT / 'assets_bin/high_ram.bin').write_bytes(high)
    return assets, pano, players


def explosion(n, h, w):
    y, x = np.mgrid[0:h, 0:w]
    d = np.hypot((x - w / 2 + .5) / (w / 2), (y - h / 2 + .5) / (h / 2))
    rng = np.random.default_rng(20 + n)
    d = d + rng.uniform(-.16, .16, d.shape)
    if n == 0: return np.where(d < .45, 3, 0)
    if n == 1: return np.where(d < .6, 3, np.where(d < .85, 2, 0))
    if n == 2: return np.where(d < .35, 2, np.where(d < .8, 3, np.where(d < 1, 2, 0)))
    if n == 3: return np.where(d < .45, 0, np.where(d < .75, 2, np.where(d < 1, 3, 0)))
    if n == 4: return np.where((d > .55) & (d < 1.05) & (rng.random(d.shape) < .5), 2, 0)
    return np.where((d > .7) & (d < 1.15) & (rng.random(d.shape) < .22), 1, 0)


def view(offset, pano=None):
    """Reference frame without objects: 144 rows of 40 bytes. Used by the tests."""
    p = pack(panorama() if pano is None else pano)
    s = pack(street(panorama() if pano is None else pano))
    rows = [p[y, offset:offset + 40] for y in range(SKY_ROWS)]
    rows += [s[street_row(y)] for y in range(SKY_ROWS, 144)]
    return np.stack(rows)


def street_row(y):
    return y - SKY_ROWS if y - SKY_ROWS < STREET_ROWS else y - SKY_ROWS - STREET_ROWS


if __name__ == '__main__':
    build()
