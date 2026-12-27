#!/usr/bin/env python3
"""Build ANTIC E (160 px, 4 shades) assets from the art of the HTML version.

Writes src/generated/stage1_assets.inc and assets_bin/high_ram.bin, the block that
InstallKernel copies under the OS ROM: walker players, lower panorama rows, street.
"""
from pathlib import Path
import ast
import functools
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


def calm(q, least):
    """Melt spots of fewer than `least` pixels into what surrounds them: on a big screen
    they look like noise. Pixels are twice as wide as high, so spots join sideways and down."""
    q = q.copy()
    h, w = q.shape
    for size in range(1, least):
        seen = np.zeros(q.shape, bool)
        for y0, x0 in np.ndindex(h, w):
            if seen[y0, x0]:
                continue
            spot, edge, seen[y0, x0] = [(y0, x0)], [], True
            for y, x in spot:
                for y1, x1 in ((y, x - 1), (y, x + 1), (y - 1, x), (y + 1, x)):
                    if 0 <= y1 < h and 0 <= x1 < w:
                        if q[y1, x1] != q[y0, x0]:
                            edge.append(q[y1, x1])
                        elif not seen[y1, x1]:
                            seen[y1, x1] = True
                            spot.append((y1, x1))
            if len(spot) <= size:
                q[tuple(np.array(spot).T)] = np.bincount(edge).argmax()
    return q


@functools.lru_cache
def panorama():
    """352 px of the ruined street, which repeats every 356 px in the original."""
    im = Image.open(ART / 'berlin-route-mono.png').convert('L').crop((100, 0, 452, 192))
    grey = np.asarray(im.resize((352, VIEW_H), Image.BOX)).astype(float)
    q = np.digitize(grey, [34, 102, 175])
    p = np.pad(q, 1, mode='edge')
    left, right, up, down = p[1:-1, :-2], p[1:-1, 2:], p[:-2, 1:-1], p[2:, 1:-1]
    lone = (q != left) & (q != right) & (q != up) & (q != down)
    q = calm(np.where(lone, left, q), 7)
    # Colour 3 is green in the street band; soldiers own it there.
    q[115:] = np.minimum(q[115:], 2)
    return q


# Zones 2..4 come from the disk. The HTML art of each uses exactly four colours.
# name, art, colours 0..2 of the shadows, street colour 1, soldiers, class of a wall
ZONES = (
    ('BERLIN', None, (0x04, 0x08, 0x0E), 0x0A, 0xBA, None),
    ('LA    ', 'la', (0x54, 0x56, 0x5C), 0x0C, 0x8C, 1),
    ('EAST  ', 'me', (0x12, 0x16, 0x1C), 0x1A, 0x0E, 2),
    ('WAR   ', 'war', (0x92, 0x96, 0x9C), 0x0C, 0x1C, 1),
)
ZONE_SECTORS = 51                # 1 table, 20 upper rows, 24 lower rows and street, 3 boss, 3 vehicles
# half width in bytes, height, hp, ticks between shots, muzzle x, y, name
BOSSES = (
    (0, 0, 0, 0, 0, 0, 'ARMORED TRAIN '),
    (6, 32, 36, 46, 38, 5, 'SIEGE DOZER   '),
    (5, 36, 40, 62, 22, 4, 'ROCKET CARRIER'),
    (6, 32, 44, 42, 46, 18, 'ASSAULT SHIP  '),
)


# Drawings by Codex: a table of names and rows of text, read as data and never run.
CODEX = ast.literal_eval((ART / 'codex/codex_sprites.py').read_text().split('S = ', 1)[1])


def boss_sprite(n):
    """Left and right half: data, data, mask, mask. The train car sits there in Berlin."""
    half, h = BOSSES[n][:2]
    q, solid = by_hand(CODEX[(None, 'BOSS_DOZER', 'BOSS_CARRIER', 'BOSS_SHIP')[n]])
    assert q.shape == (h, half * 8)
    # The first two stand on the street, where colour 3 belongs to the soldiers.
    assert n == 3 or q[115 - (129 - h):].max() < 3
    if n < 3:                    # the shade 1 is the colour of the view behind them: one step up
        top = q[:115 - (129 - h)]
        if n == 2:               # and dark glass in the cab, it would turn as light as the body
            glass = q[12:17, 25:35]
            glass[glass == 1] = 0
        top[top > 0] = np.minimum(top[top > 0] + 1, 3)
    key = keyline(solid)
    d, m = pack(q), pack(np.where(key, 0, 3))
    return b''.join(a.tobytes() for a in (d[:, :half], d[:, half:], m[:, :half], m[:, half:]))


# What a hole in a boss leaves of its picture: 8 pixels by 4 lines. The same table is in walker.pas, BossHole.
HOLE = np.array([[int(c) for c in r] for r in ('11000011', '10000001', '00000011', '11010111')])


def boss_holes(n):
    """Addresses of four holes, by turns in the left and in the right half: where the armour is thick and light."""
    if not n:
        return bytes(8)
    half, h = BOSSES[n][:2]
    q = np.stack([np.frombuffer(boss_sprite(n)[:2 * half * h], np.uint8) >> 6 - 2 * i & 3 for i in range(4)], -1)
    halves, out, taken = q.reshape(2, h, half * 4), [], []
    for k in range(4):
        best = max((int((halves[k & 1][y:y + 4, 4 * x:4 * x + 8] * (1 - HOLE)).sum()) - abs(y - h * (.3 if k < 2 else .6)) * .5, y, x)
                   for y in range(1, h - 5) for x in range(half - 1)
                   if all(i != k & 1 or abs(y - b) > 4 or abs(x - a) > 1 for i, b, a in taken))
        taken.append((k & 1, best[1], best[2]))
        out.append(0x9800 + (k & 1) * half * h + best[1] * half + best[2])
    return b''.join(a.to_bytes(2, 'little') for a in out)


# Armoured train, by Codex: . empty, 0 black, 1 shadow, 2 plate, 3 light. The lower
# 14 rows are on the street, where colour 3 belongs to the soldiers. It drives to the right.
TRAIN = [CODEX[f'TRAIN_{n}'] for n in range(3)]


def train_cars():
    """Gun car, wagon, engine: 120 bytes of picture and 120 of mask each."""
    out = b''
    for art in TRAIN:
        rows = art.split()
        assert len(rows) == 24 and all(len(r) == 20 for r in rows)
        q = np.array([[max(' 0123'.find(c) - 1, 0) for c in r] for r in rows])
        solid = np.array([[c != '.' for c in r] for r in rows])
        assert q[10:].max() < 3
        out += pack(q).tobytes() + pack(np.where(keyline(solid), 0, 3)).tobytes()
    return out


# A man who is hit, two ticks each: thrown back, knees give way, sinks, lies. Each picture is two
# lines lower than the one before; the empty lines are not stored. Idea and timing by Codex.
FALLS = ("""
    .333....
    .322...2
    ..22..2.
    .33332..
    3.333...
    ..333...
    ..33....
    ..3.3...
    .33..3..
    .3...33.
    """, """
    ........
    ........
    .333....
    .322...2
    ..22.22.
    .33333..
    3.333...
    ..3333..
    ..3..33.
    .33..33.
    """, """
    ........
    ........
    ........
    ........
    .333....
    .322....
    ..22333.
    .33333..
    3.33333.
    .33..33.
    """, """
    ........
    ........
    ........
    ........
    ........
    ........
    .33.....
    332333.3
    .2333333
    ..33.33.
    """)
# Painted into the street, 12 x 6 from row 125 on, drawn by Codex: 0 transparent. Colour 3 is
# the uniform down to row 128 and blood below. Wrecks: rows 119..129, no colour 3.
BODIES = ("""
    ............
    .33...33....
    1333331133..
    .1133331.133
    ..33333.....
    ...333......
""", """
    ............
    ....3....33.
    .33313333.13
    3311331133..
    ..333333....
    ....333.....
""", """
    ............
    ............
    ..33...3....
    331133313333
    ..3333333...
    ....333.....
""")
WRECK = """
    ..2..............2......
    ..22...2........22......
    ..2..2.2..2....22222....
    .222.2222.22...2...22...
    .2..2.2..2..2..2....2...
    .22222222222222222222222
    .21122112211221122222.22
    222222222222222222222222
    .11111111111111111111111
    ..2222....2222....1..2..
    ...22......22....11.222.
    """
TANK_WRECK = """
    ................
    ......2.........
    .....22...2.....
    ....2222222.....
    ...22112222.....
    ...2222222.22...
    .22222222222.22.
    2222112222222.22
    1111111111111111
    2.22.22.22.22.2.
    .222222.222.22..
    """


# The crate and the tower come from Codex (Walker Plus, sprites.py).
# Vehicles and aircraft drawn by hand for this size: . empty, 0 black, 1 shadow, 2 metal, 3 the colour of
# the army (white above the street). They drive to the right.
HAND = {
    'BOMBER_0': CODEX['BOMBER'],
    'PLANE_0': CODEX['PLANE'],
    'TRUCK': """
        ..33333333333333........
        .3333333333333333.2222..
        .3331333133313331.20002.
        .3331333133313331.200022
        .3331333133313331.222222
        .33313331333133310222221
        111111111111111110222212
        222222222222222222222222
        110000011000001111000001
        .0022200002220000002220.
        ..02120..02120....02120.
        ...222....222......222..
        """,
    'TANK': """
        ....1331........
        ...333333.......
        ..32233333222222
        ..33333333000000
        ..1333333310....
        .33333333333333.
        3222222222222233
        1333333333333331
        0000000000000000
        2020020020020202
        2220220220220222
        .11111111111111.
        """,
    'MINE': """
        ...33...
        ..2222..
        .222222.
        11111111
        ........
        """,
    'CRATE': """
        23333332
        32122123
        31111113
        21133112
        21133112
        21333312
        21333312
        21133112
        21133112
        31111113
        32122123
        23333332
        """,
    'TOWER': """
        .....3..........
        .....2..........
        .....2..3333....
        ....233333332...
        ...22222222222..
        ...2111111113333
        ...23112113221..
        ...22222222221..
        ..3333333333333.
        ..1222222222221.
        ...321.....32...
        ...321.....32...
        ...322.....32...
        ...2122...221...
        ...21.22.2221...
        ...21..232.21...
        ...21.2222.21...
        ...2122..2221...
        ...322....232...
        ...3333333332...
        ...221....222...
        ...221...2222...
        ..2222..22.222..
        ..221.222..122..
        ..22122222.122..
        ..2222...22222..
        .23332.....3332.
        .22222.....2222.
        """,
}
# Men eight pixels wide. A round helmet, a grey face and rifle and one clear step keep them
# readable. The runners leave the last column empty: it is needed to move them.
MEN = {
    'PARA_0': """
        ..3333..
        .333333.
        33333333
        3.3333.3
        .1....1.
        ..1..1..
        ..1221..
        .222222.
        ...22...
        ..2222..
        .22..22.
        .2....2.
        """,
    'PARA_1': """
        ..3333..
        .333333.
        33333333
        3.3333.3
        .1....1.
        ..1..1..
        ..1221..
        .222222.
        ...22...
        ...222..
        ...2.2..
        ..22.2..
        """,
}
# The man on the rope.
CLIMB = ("""
    ...333..
    .2.223..
    .3..22..
    .33.33..
    ..33333.
    ...33.3.
    ...33.2.
    ..3333..
    .33..3..
    .3...33.
    """, """
    ..333...
    ..322.2.
    ..22..3.
    ..33.33.
    .33333..
    .3.33...
    .2.33...
    ..3333..
    ..3..33.
    .33...3.
    """)
# Two steps in eight pictures, two pixels of the way each: heel, bent knee, push, both feet off the ground,
# then the same with the other leg and the rifle raised. He sinks one line on the bent knee.
RUN = ("""
    ..333...
    ..322...
    ..22....
    .333....
    .332222.
    .333....
    ..33....
    .2333...
    22..33..
    2....33.
    """, """
    ........
    ..333...
    ..322...
    ..22....
    .333....
    .332222.
    ..33....
    .2233...
    22.33...
    ..333...
    """, """
    ..333...
    ..322...
    ..22....
    .333....
    .332222.
    .333....
    ..33....
    ..3322..
    .33..2..
    .3..2...
    """, """
    ..333...
    ..322...
    ..22....
    .333.22.
    .33322..
    .333....
    ..33....
    .3322...
    33..22..
    ........
    """, """
    ..333...
    ..322...
    ..22....
    .333.22.
    .33322..
    .333....
    ..33....
    .3322...
    33..22..
    3....22.
    """, """
    ........
    ..333...
    ..322...
    ..22....
    .333.22.
    .33322..
    ..33....
    .3322...
    33.22...
    ..222...
    """, """
    ..333...
    ..322...
    ..22....
    .333....
    .332222.
    .333....
    ..33....
    ..2233..
    .22..3..
    .2..3...
    """, """
    ..333...
    ..322...
    ..22....
    .333....
    .332222.
    .333....
    ..33....
    .2233...
    22..33..
    ........
    """)
# The special man of a zone while he takes aim (Berlin: grenade, L.A.: launcher), and the drone.
SPECIAL = CODEX['SPECIAL_0'], CODEX['SPECIAL_1']
# He has come close enough: legs apart, the rifle at his shoulder; then with the flash.
STAND = ("""
    ..333...
    ..322...
    ..22....
    .333....
    .3332222
    .333....
    ..33....
    ..333...
    .33.33..
    33...33.
    """, """
    ..333...
    ..322...
    ..22....
    .333.22.
    .3332222
    .333.22.
    ..33....
    ..333...
    .33.33..
    33...33.
    """)
# Every second man goes down on one knee instead; also seen while a man gets up.
KNEEL = ("""
    ..333...
    ..322...
    .3322222
    .333.3..
    ..33333.
    .33..33.
    333..33.
    """, """
    ..333...
    ..322.2.
    .3322222
    .333.32.
    ..33333.
    .33..33.
    333..33.
    """)
# On his way down to the street.
DIVE = """
    .....333
    .....322
    ..333222
    33333322
    3.333...
    """
# Thrown up by the shot: arms wide, level, head down.
TOSS = ("""
    .2..333.
    ..3.322.
    ..3333.3
    ...3333.
    ..333...
    .33.33..
    .3...33.
    """, """
    3.......
    33.3....
    .33333.2
    ..3333.3
    .33.3322
    .3...333
    ......33
    """, """
    .33...3.
    ..33.33.
    ...333..
    ..3333..
    .3.3333.
    .3.223.3
    ...333..
    """)
# The walker comes for him: he turns back and runs with his hands up.
PANIC = ("""
    3..333..
    33.223.3
    .3..2233
    ..33333.
    ...333..
    ...333..
    ....33..
    ...3322.
    .333..22
    .....2..
    """, """
    ..333..3
    3.223.33
    33..22..
    .33333..
    ...333..
    ...333..
    ....33..
    ..2333..
    ..2.33..
    .22..33.
    """)
# The climber on his way from the right edge: the stride and the push of RUN, turned round.
LEFT = tuple('\n'.join(row[::-1] for row in RUN[k].split()) for k in (0, 2))
# He has thrown himself down, the rifle points at the walker.
PRONE = """
    ......333...
    ......322...
    ..3333.22222
    333.3333....
    33...33.....
    """
DRONE = CODEX['DRONE']
# Smoke which moves up through a window: line 0 follows line 15 without a seam.
SMOKE = """
    ...11...
    ..1110..
    ..11110.
    .111100.
    .1110000
    .0111100
    ..011110
    ..00110.
    ...100..
    ..1110..
    .111110.
    11111000
    0111100.
    .0111110
    ..11110.
    ..0110..
    """



def machine_mask(name, body):
    """Machines get a black frame, only aircraft none in front of a bright sky."""
    if name.startswith(('HELI', 'PLANE', 'BOMBER')):
        cover = thin_line(body > 0, name.startswith('HELI'))
    else:
        cover = keyline(body)
    return pack(np.where(cover, 0, 3)).tobytes()


def machine(name, n):
    """Picture and shape of a machine in zone n, and the ending of its names there. What has no
    picture of its own (NAME_n, second rotor HELI_B_n) is taken from Berlin."""
    berlin = sprites()[name]
    own = f"{name.removesuffix('_0')}_{n}" if name != 'HELI_1' else f'HELI_B_{n}'
    if not n or own not in CODEX:
        return berlin, SOLID.get(name, 0), ''
    q, solid = by_hand(CODEX[own])
    assert q.shape == berlin.shape, (own, q.shape)
    return q, solid, f'_{n}'


def vehicles(n):
    """The machines of one zone in the order they have in memory, LoadZone replaces them in
    one piece.
    The last table turns the lowest three rows of truck and tank into their second picture."""
    out, turn = {}, {}
    for name in ('TANK', 'HELI_0', 'HELI_1', 'BOMBER_0', 'PLANE_0', 'TRUCK'):
        q, solid, zone = machine(name, n)
        out[f'SPR_{name}_D'], out[f'SPR_{name}_M'] = pack(q).tobytes(), machine_mask(name, q + solid)
        if name in WHEELS:
            b, low = by_hand(CODEX[WHEELS[name] + zone])
            assert (solid[-3:] == low).all(), (name, n)       # one mask serves both
            turn[name] = (pack(q[-3:]) ^ pack(b)).tobytes()
    out['WHEEL_TURN'] = turn['TRUCK'] + turn['TANK']
    assert sum(map(len, out.values())) == VEHICLE_BYTES
    return out


def by_hand(art):
    """Colours and the mask of what is not empty."""
    rows = art.split()
    assert len({len(r) for r in rows}) == 1, [len(r) for r in rows]
    return np.array([[int(c) if c != '.' else 0 for c in r] for r in rows]), np.array([[c != '.' for c in r] for r in rows])


RUN_BYTES = 80         # the four unmoved pictures of a run come first


def man_art(art):
    """Rows of a man in colours 2 and 3 only: the game takes the shape from the high bit of a pixel."""
    ink, solid = by_hand(art)
    assert (ink != 1).all() and ((ink > 0) == solid).all(), art
    return pack(ink).tobytes()


def tank_flash(n):
    """What turns the upper half of the tank of zone n into the one which has just fired:
    picture, then shape."""
    q, solid, zone = machine('TANK', n)
    top, cover = by_hand(CODEX['TANK_FIRE' + zone])
    fire, full = np.vstack([top, q[6:]]), np.vstack([cover, np.broadcast_to(solid, q.shape)[6:]])
    was, now = (np.frombuffer(machine_mask('TANK', b), np.uint8) for b in (q + solid, fire + full))
    assert top.shape == (6, 16) and (was[24:] == now[24:]).all(), n
    return (pack(q[:6]) ^ pack(top)).tobytes() + (was ^ now)[:24].tobytes()


def drawn_art(art):
    q = np.array([[max('.123'.find(c), 0) for c in row] for row in art.split()])
    return pack(q).tobytes()


@functools.lru_cache
def zone_panorama(art):
    """176 px of route a and 176 px of route b; 1.4 art pixels each, ground at row 119."""
    halves = []
    for route, x0 in (('a', 0), ('b', 170)):
        rgb = np.asarray(Image.open(ART / 'zones' / f'{art}-{route}.png').convert('RGB')).astype(int).sum(2)
        cls = np.unique(rgb, return_inverse=True)[1].reshape(rgb.shape)
        im = Image.fromarray((cls * 80).astype(np.uint8)).crop((x0, 0, x0 + 246, 192))
        top = np.asarray(im.crop((0, 0, 246, 178)).resize((176, SKY_ROWS), Image.BOX))
        low = np.asarray(im.crop((0, 178, 246, 192)).resize((176, VIEW_H - SKY_ROWS), Image.BOX))
        halves.append(np.vstack([top, low]).astype(float) / 80)
    q = np.digitize(np.hstack(halves), [.5, 1.4, 2.2])
    for _ in range(2):           # stray dots would look like bullets
        p = np.pad(q, 1, mode='edge')
        near = np.stack([p[1:-1, :-2], p[1:-1, 2:], p[:-2, 1:-1], p[2:, 1:-1]])
        lone = np.all(near != q, axis=0)
        q = np.where(lone, np.sort(near, axis=0)[1], q)
    q = calm(q, 5 if art == 'me' else 3)      # small windows stay lit
    # The dithered road would hide soldiers: keep only broad horizontal patches.
    road = np.asarray(Image.fromarray((np.minimum(q[119:133], 1) * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur((6, 1))))
    q[119:133] = road > 150
    q[115:] = np.minimum(q[115:], 2)
    return q


def no_suns(q):
    """The sun would pass by together with the street, twice a round. The sky stays empty instead."""
    q = q.copy()
    x, y = np.meshgrid(np.arange(q.shape[1]), np.arange(q.shape[0]))
    # middle, half axes, then the roofs before it: up to this column down to this row
    for cx, cy, rx, ry, roofs in ((30, 54, 18, 36, ((23, 67), (42, 86), (60, 60))), (264, 58, 19, 37, ((246, 0), (264, 73), (270, 50), (300, 85)))):
        disc = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1
        roof = np.zeros(q.shape[1], int)
        for col, row in reversed(roofs):
            roof[:col + 1] = row
        q[disc & (y < roof) & (q > 1)] = 1
    return q


def quiet(q, art):
    """A background that steps back: colour 3 is left to the enemies, the walker and the blasts."""
    q = q.copy()
    if art == 'me':
        q = no_suns(q)
    up, was = q[:115], q[:115].copy()
    if art == 'war':
        up[:] = np.array([0, 1, 1, 2])[was]       # the floors go, the lit ones stay as lines
        edge = np.array([[all(was[y + k, x] >= 2 for k in range(12)) for x in range(was.shape[1])] for y in range(len(was) - 12)])
        for y, x in zip(*np.nonzero(edge)):        # and so do the corners of the towers
            up[y:y + 12, x] = 2
    else:
        up[:] = np.minimum(was, 2)
        if art == 'me':
            up[88:][was[88:] == 3] = 1             # rubble before the walls
            wall = (was[1:88] == 2) & (was[:87] == 3)
            up[1:88][wall] = 0                     # a shadow under each roof
    q[113:119] = np.minimum(q[113:119], 1)         # nothing light behind the heads
    q[:115] = calm(q[:115], 6)
    return q


def zone_pano(n):
    return panorama() if n == 0 else quiet(zone_panorama(ZONES[n][1]), ZONES[n][1])


def zone_info(n, pano):
    """71 bytes: views, sniper windows (x0, y0, x1, y1), five colours, name, boss."""
    name, _, shades, road, men, wall = ZONES[n]
    spots = sniper_spots(zone_panorama(ZONES[n][1]) if n else pano, wall)
    info = list(VIEWS) + [s[i][k] for i in (0, 1) for k in (0, 1) for s in spots]
    info = bytes(info + [*shades, road, men]) + name.encode()
    assert len(info) == 51
    half, h, hp, wait, mx, my, title = BOSSES[n]
    return info + bytes((half, h, hp, wait, mx, my)) + title.encode()


def zone_blob(n):
    pano = zone_pano(n)
    strip = pack(pano)[:SKY_ROWS]
    low, high = strip[:LOW_ROWS].tobytes(), strip[LOW_ROWS:].tobytes() + pack(street(pano)).tobytes()
    blob = (zone_info(n, pano) + tank_flash(n) + boss_holes(n)).ljust(256, b'\0') + low.ljust(20 * 256, b'\0') + high.ljust(24 * 256, b'\0')
    blob += (boss_sprite(n) if n else train_cars()).ljust(3 * 256, b'\0')
    blob += (b''.join(vehicles(n).values()) + air_shapes(n)).ljust(3 * 256, b'\0')
    assert len(blob) == ZONE_SECTORS * 256
    return blob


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


def thin_line(solid, rotor):
    """Outline of the four direct neighbours only, none around the rotor."""
    p = np.pad(solid, 1)
    key = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    if rotor:
        key[:2] = solid[:2]
    return key


SOLID = {}
WHEELS = {'TRUCK': 'TRUCK_WHEELS', 'TANK': 'TANK_TRACKS'}
VEHICLE_BYTES = 710              # also in walker.pas, LoadZone
AIR = ('HELI', 'PLANE', 'DRONE', 'BOMBER')
SHAPE_BYTES = 112                # room at $0340, see SHAPES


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


def sniper_spots(pano, wall=None):
    """Two window-sized places left of the walker for each view: the darkest ones in
    Berlin, otherwise the ones best surrounded by the wall colour."""
    spots = []
    for ofs in VIEWS:
        found = []
        for sy in (24, 28, 34, 40, 60, 64, 68, 72):     # never across the row 51 split
            for x in range(12, 81, 4):
                box = pano[sy - 6:sy + 5, ofs * 4 + x:ofs * 4 + x + 8]
                around = pano[sy - 9:sy + 8, ofs * 4 + x - 4:ofs * 4 + x + 12]
                if wall:
                    cost = np.array([2, 0, .7, 1.5] if wall == 1 else [1, 2, 0, 1])
                    found.append((cost[around].sum() + abs(sy - 60) * .15, x, sy))
                    continue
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
    # Aircraft: a dark belly, a body the players tint blue and a lit upper edge.
    metal = lambda p: 1 if lum(p) < 62 else 2 if lum(p) < 150 else 3
    edge = (1, 1.1, 1, 1.35)
    s = {
        'HELI_0': small('helicopter-v2/00.png', 16, 12, 16, 12, metal, flip=True, weight=edge),
        'HELI_1': small('helicopter-v2/02.png', 16, 12, 16, 12, metal, flip=True, weight=edge),
    }
    for name, art in (MEN | HAND | {'SOL_0': RUN[0]}).items():
        s[name], SOLID[name] = by_hand(art)
    # The top of the tower stands above the street band, where colour 3 is white.
    top = s['TOWER'][:14].copy()
    s['TOWER'] = shade(s['TOWER'])
    s['TOWER'][:14] = top
    for name in ('PARA_0', 'PARA_1'):        # white canopy, the man gets his colour from a player
        s[name][6:] = np.minimum(s[name][6:], 2)
    return s


def tint(q, solid, k):
    """Player of eight pixels, k screen pixels each, over the body (2) of an aircraft."""
    out = np.zeros((12, 8), bool)
    for r in range(len(q)):
        for c in range(min(8, q.shape[1] // k)):
            cell = q[r, c * k:c * k + k]
            out[r, c] = solid[r, c * k:c * k + k].all() and (cell == 2).sum() * 2 >= k > (cell == 3).sum() * 2
    return out


def air_shapes(n):
    """Blue bodies of the aircraft of zone n, twelve lines each in the order of AIR."""
    out = b''
    for name in AIR:
        if name == 'DRONE':
            bits = tint(*by_hand(DRONE), 2)
        else:
            q, solid, zone = machine(name + '_0', n)
            if not zone and name == 'HELI':
                solid = SOLID['helicopter-v2/00.png']
            bits = tint(q, solid, 4 if name == 'BOMBER' else 2)
            if name == 'HELI':          # one shape serves both pictures of the rotor
                q, solid, zone = machine('HELI_1', n)
                assert (tint(q, solid if zone else SOLID['helicopter-v2/02.png'], 2) == bits).all()
        out += np.packbits(bits, axis=1).tobytes()
    return out


def shapes(drawn):
    """Players over whatever is up in the air. Twelve lines each; tables share empty lines."""
    # Only the first and the last picture of a fall are seen above the street.
    men = {f'FALL{n}': (by_hand(FALLS[n])[0] == 3)[2 * n:] for n in (0, 3)}
    men |= {'SNIPER': drawn['SOL_0'][:9] == 3}
    for n in '01':
        men['PARA' + n] = drawn['PARA_' + n] == 2
    table, at = bytes(1), {}            # number 0 means none
    for n in ('FALL0', 'SNIPER', 'FALL3', 'PARA0', 'PARA1'):
        bits = men[n]
        rows = np.packbits(np.vstack([bits, np.zeros((12 - len(bits), 8), bool)]), axis=1).tobytes()
        lap = next(k for k in range(12, -1, -1) if table[1:].endswith(rows[:k]))
        at[n] = len(table) - lap
        table += rows[lap:]
    # LoadZone replaces this part, so every zone has it at the same place.
    for k, n in enumerate(AIR):
        at[n] = len(table) + 12 * k
    table += air_shapes(0)
    return table, at


def build():
    src = (ART / 'base.inc').read_text().replace('tools/export_stage1_inc.py', 'tools/gr15.py')
    src = re.sub(r'  BG_STRIDE = .*\n  BG_H .*\n', f'  PANO_WB   = {STRIP_WB};   {{ 352 px of panorama }}\n'
                 f'  PANO_ROWS = {SKY_ROWS};\n  PANO_LOW  = {LOW_ROWS};   {{ rows kept in the program, the rest is under the ROM }}\n'
                 f'  STREET_ROWS = {STREET_ROWS};\n@TABLES@', src)
    src = re.sub(r'  SPR_(BOMBER|PLANE)_1_[DM]:[^;]*;\n?', '', src)      # the same as the first ones
    # One table per blast colour set, six phases of 36 bytes each.
    src = re.sub(r'  SPR_(CAR|SOL_\w+)_[DM]:[^;]*;\n?', '', src)
    src = re.sub(r'CAR_H     = 14;.*', 'CAR_H     = 24;', src)
    src = re.sub(r'  SPR_EXP_\d_[DM]:[^;]*;\n?', '', src)
    phases = [by_hand(CODEX[f'EXPLOSION_{n}'])[0] for n in range(6)]
    exp = {'SPR_EXPA_D': phases}     # the game derives the street set, see StreetBlasts
    exp = {k: b''.join(pack(q).tobytes() for q in v) for k, v in exp.items()}
    exp['SPR_EXP_M'] = b''.join(pack(np.where(keyline(q) if n < 3 else q > 0, 0, 3)).tobytes()
                                 for n, q in enumerate(phases))     # no black frame around splinters and smoke
    src = src.rstrip() + '\n\n' + ''.join(
        f'  {k}: array[0..{len(v) - 1}] of Byte = (\n    ' + ',\n    '.join(
            ', '.join(f'${b:02X}' for b in v[i:i + 16]) for i in range(0, len(v), 16)) + '\n  );\n\n' for k, v in exp.items())
    for n, art in enumerate(FALLS):
        assert not by_hand(art)[1][:2 * n].any()
    for name, art in (('BODY_ART', b''.join(map(drawn_art, BODIES))), ('WRECK_ART', drawn_art(WRECK)), ('TANK_WRECK', drawn_art(TANK_WRECK))):
        src += f'  {name}: array[0..{len(art) - 1}] of Byte = ({", ".join(map(str, art))});\n\n'
    ink, solid = by_hand(SMOKE)
    smoke = pack(ink).tobytes() + pack(np.where(solid, 0, 3)).tobytes()
    src += f'  SPR_SMOKE: array[0..{len(smoke) - 1}] of Byte = ({", ".join(map(str, smoke))});\n\n'
    flames = [by_hand(CODEX[f'FIRE_{n}']) for n in range(3)]
    fire = b''.join(pack(q).tobytes() + pack(np.where(keyline(q), 0, 3)).tobytes() for q, _ in flames)   # bright houses behind it
    assert len(fire) == 96 and not any((q[3:] == 3).any() for q, _ in flames)     # the street begins there
    src += f'  SPR_FIRE: array[0..95] of Byte = ({", ".join(map(str, fire))});\n\n'
    ink, solid = by_hand(DRONE)
    drone = pack(ink).tobytes() + pack(np.where(keyline(ink + solid), 0, 3)).tobytes()
    src += f'  SPR_DRONE: array[0..{len(drone) - 1}] of Byte = ({", ".join(map(str, drone))});\n\n'
    # Men without a mask, procedure Man finds it.
    art, consts, n = b'', '', 0
    poses = []
    for name, pictures in (('STAND', (STAND[0],)), ('KNEEL', (KNEEL[0],)), ('STAND_FIRE', (STAND[1],)), ('KNEEL_FIRE', (KNEEL[1],)),
                           ('PRONE', (PRONE,)), ('DIVE', (DIVE,)), ('SPECIAL', SPECIAL), ('TOSS', TOSS),
                           ('FALL', ['\n'.join(a.split()[2 * k:]) for k, a in enumerate(FALLS)]), ('CLIMB', CLIMB), ('PANIC', PANIC), ('LEFT', LEFT)):
        consts += f'  MAN_{name} = {n};\n'
        for a in pictures:
            poses.append((RUN_BYTES + len(art), len(a.split())))
            art += man_art(a)
            n += 1
    art = b''.join(map(man_art, RUN[::2])) + art
    src = src.replace('@TABLES@', consts + '@TABLES@')
    (ROOT / 'src/generated/men.asm').write_text('; By tools/gr15.py: where the pictures MAN_* begin and how many lines they have\n'
        'pic_lo:\n    .byte ' + ','.join(f'<(adr.MEN_ART+{at})' for at, _ in poses) +
        '\npic_hi:\n    .byte ' + ','.join(f'>(adr.MEN_ART+{at})' for at, _ in poses) +
        '\npic_h:\n    .byte ' + ','.join(str(h) for _, h in poses) + '\n')
    src += f'  MEN_ART: array[0..{len(art) - 1}] of Byte = ({", ".join(map(str, art))});\n\n'
    # Sniper: black recess, the man, his rifle, a ledge; the last column is the flash.
    man = np.zeros((11, 12), int)
    man[1:10, :8] = sprites()['SOL_0'][:9]
    man[5, 4:8] = 3
    man[4, 8] = man[5, 9] = man[6, 8] = 3
    man[10, :8] = 2
    data = pack(man).tobytes() + bytes((0, 0, 255)) * 11
    src += f'  SPR_SNIPER: array[0..{len(data) - 1}] of Byte = ({", ".join(map(str, data))});\n\n'
    pat = r'\b(BG_BERLIN_DATA|SPR_\w+_[DM]):\s*array\[0\.\.\d+\]([^=]*)=\s*\((.*?)\);'
    old = {k: bytes(int(v, 16) for v in re.findall(r'\$([0-9A-Fa-f]{2})', body))
           for k, _, body in re.findall(pat, src, re.S)}
    assets = dict(old)
    pano = panorama()
    strip = pack(pano)[:SKY_ROWS]
    assets['BG_BERLIN_DATA'] = strip[:LOW_ROWS].tobytes()
    info = ', '.join(map(str, zone_info(0, pano) + tank_flash(0) + boss_holes(0)))
    src = src.replace('@TABLES@', f'  ZONE_SECTORS = {ZONE_SECTORS};\n'
                      '  { eight views, sniper windows, five colours, name, boss, tank firing, holes in the boss; the disk loader replaces it }\n'
                      f'  ZONE_INFO: array[0..126] of Byte = ({info});\n')
    grids = walker()
    # One table: four cabs (level, 18 and 36 degrees up, 18 down), then nine leg poses.
    cabs, legs = [], []
    for n, g in enumerate(grids):
        d, m, p = split_walker(g, 81)
        if n == 0 or n > 8:
            cabs.append((d[:24], m[:24], p[:24]))
        if n <= 8:
            legs.append((d[24:], m[24:], p[24:]))
    parts = cabs + legs
    src = re.sub(r'  SPR_WALKER_\d_[DM]:[^;]*;\n?', '', src).rstrip() + '\n\n'
    # Few pairs of picture and mask bytes occur, so store their numbers and two short tables.
    ink, hole = (b''.join(part[k].tobytes() for part in parts) for k in (0, 1))
    pairs = sorted(set(zip(ink, hole)))
    codes = bytes(map(pairs.index, zip(ink, hole)))
    for k, v in (('SPR_WALKER', codes), ('WALKER_INK', bytes(p[0] for p in pairs)), ('WALKER_HOLE', bytes(p[1] for p in pairs))):
        rows = ',\n    '.join(', '.join(f'${b:02X}' for b in v[i:i + 16]) for i in range(0, len(v), 16))
        src += f'  {k}: array[0..{len(v) - 1}] of Byte = (\n    {rows}\n  );\n\n'
    assert not any((by_hand(a)[0][:, 7:] > 0).any() for a in RUN)       # room to move them
    steps = b''.join(map(man_art, RUN[1::2]))
    (ROOT / 'assets_bin/men_steps.bin').write_bytes(steps)
    drawn = sprites()
    table, at = shapes(drawn)
    assert len(table) <= SHAPE_BYTES, len(table)
    for n, v in at.items():
        src = src.replace('  ZONE_SECTORS =', f'  SHP_{n} = {v};\n  ZONE_SECTORS =', 1)
    for key in list(assets):
        if not key.endswith('_D') or 'WALKER' in key or 'EXP' in key:
            continue
        name = key[4:-2]
        wb = int(re.search(r'\b' + name.split('_')[0] + r'_WB\s*=\s*(\d+)', src)[1])
        raw = np.frombuffer(assets[key], np.uint8).reshape(-1, wb)
        q = np.stack([(raw >> 6 - 2 * i) & 3 for i in range(4)], -1).reshape(raw.shape[0], -1).astype(int)
        if name in drawn:
            assert drawn[name].shape == q.shape, (name, q.shape)
            q = drawn[name]
        assets[key] = pack(q).tobytes()
        body = q + SOLID.get(name, 0)
        assets[key[:-1] + 'M'] = (pack(np.where(body > 0, 0, 3)).tobytes() if name.startswith('PARA')
                                  else machine_mask(name, body))

    def emit(m):
        data = assets[m[1]]
        lines = [', '.join(f'${v:02X}' for v in data[i:i + 16]) for i in range(0, len(data), 16)]
        return f'{m[1]}: array[0..{len(data) - 1}]{m[2]}= (\n    ' + ',\n    '.join(lines) + '\n  );'
    src = re.sub(pat, emit, src, flags=re.S)
    machines = vehicles(0)
    src = re.sub(rf"  ({'|'.join(machines)}): array[^;]*;\n+", '', src).rstrip() + '\n\n  { The machines of the zone, one block for LoadZone }\n'
    for k, v in machines.items():
        assert assets.get(k, v) == v, k
        src += f'  {k}: array[0..{len(v) - 1}] of Byte = ({", ".join(map(str, v))});\n'
    (ROOT / 'src/generated/stage1_assets.inc').write_text(src)
    columns = lambda group: b''.join(part[2].T.tobytes() for part in group)
    players = columns(cabs[:1] + legs)
    tilted = columns(cabs[1:])
    assert len(players) == 720 and len(tilted) == 216
    high = players + strip[LOW_ROWS:].tobytes() + pack(street(pano)).tobytes()
    assert len(high) == 720 + (SKY_ROWS - LOW_ROWS) * STRIP_WB + STREET_ROWS * 40 == 6808
    high += tilted                   # goes to $1E88
    high += table.ljust(SHAPE_BYTES, b'\0')     # goes to $0340
    (ROOT / 'assets_bin/train.bin').write_bytes(train_cars())      # goes to $9800
    (ROOT / 'assets_bin/high_ram.bin').write_bytes(high)
    (ROOT / 'assets_bin/campaign.bin').write_bytes(b''.join(map(zone_blob, range(len(ZONES)))))
    return assets, pano, players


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
    import pictures
    (ROOT / 'assets_bin/pictures.bin').write_bytes(pictures.blob())
