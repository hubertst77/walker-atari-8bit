#!/usr/bin/env python3
"""Build ANTIC E (160 px, 4 shades) assets from the art of the HTML version.

Writes src/generated/stage1_assets.inc and assets_bin/high_ram.bin, the block that
InstallKernel copies under the OS ROM: walker players, lower panorama rows, street.
"""
from pathlib import Path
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


def bits(art, halo=False):
    """1 bit per dot: # lit, 0 dark, . empty. Returns picture and mask bytes."""
    rows = art.split()
    assert len({len(x) for x in rows}) == 1, [len(x) for x in rows]
    g = np.array([list(x) for x in rows])
    cover = g != '.'
    if halo:                     # one dark dot around a man, or he melts into the tank behind him
        cover = np.asarray(Image.fromarray(cover.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(3))) > 0
    return np.packbits(g == '#', axis=1), np.packbits(~cover, axis=1)


def road(q, first):
    """Prototype: the same street, its three greys as a pattern of dots twice as fine."""
    out = pack(q)
    y, x = np.mgrid[0:q.shape[0], 0:q.shape[1] * 2]
    v = np.repeat(q, 2, axis=1)
    dots = (v == 1) & ((x * 3 + y * 5) % 16 == 0) | (v >= 2) & ((x + y) % 2 == 0)
    for k, (sx, sy, n) in enumerate(((1, 2, 2), (1, 2, 4), (3, 5, 8), (3, 5, 16))):       # the kerb fades into the asphalt
        row = (y + first == 115 + k)
        dots = np.where(row, (v >= 2) & ((x * sx + y * sy) % n == 0), dots)
    fine = np.packbits(dots, axis=1)
    at = max(0, 115 - first)
    out[at:] = fine[at:]
    return out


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
    ('LA    ', 'la', (0x54, 0x58, 0x5C), 0x5A, 0x8C, 1),
    ('EAST  ', 'me', (0x12, 0x18, 0x1C), 0x1A, 0x0C, 2),
    ('WAR   ', 'war', (0x94, 0x98, 0x9C), 0x9A, 0x2A, 1),
)
ZONE_SECTORS = 48                # 1 table, 20 upper rows, 24 lower rows and street, 3 boss
# art box, half width in bytes, height, shades, hp, ticks between shots, muzzle x, y, name
BOSSES = (
    (None, 0, 0, (), 0, 0, 0, 0, 'ARMORED TRAIN '),
    ((80, 58, 571, 281), 6, 32, (36, 52, 78), 36, 46, 38, 5, 'SIEGE DOZER   '),
    ((97, 344, 520, 556), 5, 36, (40, 50, 64), 40, 62, 22, 4, 'ROCKET CARRIER'),
    ((73, 630, 536, 807), 6, 32, (34, 46, 76), 44, 42, 46, 18, 'ASSAULT SHIP  '),
)


def boss_sprite(n):
    """Left and right half: data, data, mask, mask. The train car sits there in Berlin."""
    box, half, h, cuts = BOSSES[n][:4]
    im = Image.open(HTML / 'enemies/zone-bosses.png').convert('RGBA').crop(box)
    px = np.asarray(im).astype(int)
    lum_ = .3 * px[..., 0] + .59 * px[..., 1] + .11 * px[..., 2]
    on = px[..., 3] > 127
    cuts = np.percentile(lum_[on], cuts)
    w = half * 8
    q, solid = np.zeros((h, w), int), np.zeros((h, w), bool)
    for r in range(h - 1):
        for c in range(w - 2):
            cell = (slice(int(r * px.shape[0] / (h - 1)), int(np.ceil((r + 1) * px.shape[0] / (h - 1)))),
                    slice(int(c * px.shape[1] / (w - 2)), int(np.ceil((c + 1) * px.shape[1] / (w - 2)))))
            if on[cell].mean() < .45:
                continue
            votes = np.bincount(np.digitize(lum_[cell][on[cell]], cuts), minlength=4) * [1.15, 1, 1, 1.3]
            q[r + 1, c + 1], solid[r + 1, c + 1] = votes.argmax(), True
    if n < 3:                    # stands on the street, where colour 3 belongs to the soldiers
        q[115 - (129 - h):] = np.minimum(q[115 - (129 - h):], 2)
    if n == 1:                   # the barrel is too thin to survive the shrinking
        q[4, 27:38], q[5, 27:38], solid[4:6, 27:38] = 3, 2, True
        q[3:7, 34:37], solid[3:7, 34:37] = 3, True
        solid[7:12, 25:36] = True   # no flames of the background under it
    key = np.asarray(Image.fromarray((solid * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0
    d, m = pack(q), pack(np.where(key, 0, 3))
    return b''.join(a.tobytes() for a in (d[:, :half], d[:, half:], m[:, :half], m[:, half:]))


# Armoured train, drawn by hand: . empty, 0 black, 1 shadow, 2 plate, 3 light. The lower
# 14 rows are on the street, where colour 3 belongs to the soldiers. It drives to the right.
TRAIN = (
    """
    ....................
    .....33333..........
    ....3222223.........
    ....32222223333333..
    ....32112222222223..
    ....21222221111111..
    .....111111.........
    .333333333333333333.
    .322222222222222223.
    .212121212121212121.
    .222222222222222222.
    .211112211112211112.
    .210012210012210012.
    .222222222222222222.
    .121212121212121212.
    .111111111111111111.
    22222222222222222222
    11111111111111111111
    ..222..222....222...
    .21012.1012..21012..
    .20202.0202..20202..
    .21012.1012..21012..
    ..222..222....222...
    ....................
    """, """
    ....................
    ....................
    ....................
    ....................
    ....................
    ...33333333333333...
    ..3222222222222223..
    .333333333333333333.
    .111111111111111111.
    .232212333332122232.
    .222212221222122222.
    .211212212122121122.
    .200212122212120022.
    .211212212122121122.
    .222212221222122222.
    .111111111111111111.
    22222222222222222222
    11111111111111111111
    ..222..222....222...
    .21012.1012..21012..
    .20202.0202..20202..
    .21012.1012..21012..
    ..222..222....222...
    ....................
    """, """
    ............33333...
    .33333333....3221...
    .32222222....3221...
    ..211112.....3221...
    ..213312.33..3221...
    ..213312322..3221...
    ..2133123333333333..
    ..21111232222222223.
    ..222222222122221223
    ..211112212122221221
    ..222222212122221221
    ..211112221122221120
    ..212212221122221121
    ..211112221122221122
    ..222222111111111112
    .111111111111111111.
    22222222222222222222
    11111111111111111122
    ..222...222..222.122
    .21012.21012.1012.12
    .20202.20202.0202.12
    .21012.21012.1012...
    ..222...222..222....
    ....................
    """)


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


# Painted into the street: 0 transparent. Rows 124..134 for bodies, colour 3 is the
# uniform down to row 128 and blood below. Rows 119..129 for wrecks, no colour 3.
BODIES = ("""
    ................
    ................
    ............33..
    ...33.333333.3..
    .33..333333.....
    .....3333333....
    .......3333.....
    ................
    ................
    ................
    ................
    """, """
    ................
    ....33..........
    ....33.....3....
    ......333333.33.
    .......33333...3
    ....33333.......
    ..33333333......
    ....333.........
    ................
    ................
    ................
    """, """
    ................
    ................
    ................
    ....3.....33....
    .333.333333..33.
    ...33333333.3...
    .33333.3333333..
    ....3....333....
    ................
    ................
    ................
    """)
WRECK = """
    ......2.................
    ......21......2.........
    .....212.....12....2....
    ..2..2122...2212..21....
    ..22212222.2222122211...
    .2112222122222112222121.
    .22221111222212222112222
    221222222111222222222122
    111111111111111111111111
    .122121122121.122112121.
    1.1..111.11..11.1.1..1..
    """


# Vehicles drawn by hand for this size: . empty, 0 black, 1 shadow, 2 metal, 3 the colour of
# the army (white above the street). They drive to the right.
HAND = {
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
        .333333.
        33333333
        33233233
        2.2..2.2
        .2.22.2.
        ..2..2..
        22222222
        22233222
        22333322
        22233222
        22222222
        11111111
        """,
}
# The special man of a zone while he takes aim (Berlin: grenade, L.A.: launcher), and the drone.
SPECIAL = ("""
    .2.33...
    .3.33...
    .33333..
    ..3333..
    ..33133.
    ..333...
    ..3133..
    ..33.33.
    .33..33.
    .33...3.
    """, """
    ........
    ...33...
    ...33...
    22222222
    21111112
    .3333...
    .33313..
    .333333.
    ..33.33.
    .333.33.
    """)
# He has thrown himself down, the rifle points at the walker.
PRONE = """
    ......333...
    ......3312..
    ...333332222
    33333333.3..
    33.333......
    """
DRONE = """
    2222........2222
    ..11........11..
    ..222333333222..
    .22222233222222.
    ..222230032222..
    ....22222222....
    ......3..3......
    """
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



H_ART = {
    'SOL_0': """
        ....###.........
        ...#####........
        ....0##.........
        ..####..........
        .##0#########...
        .##.####........
        ....###.........
        ...##.##........
        ..##...##.......
        ..#.....##......
        """,
    'SOL_1': """
        ....###.........
        ...#####........
        ....0##.........
        ..####..........
        .##0#########...
        .##.####........
        ....###.........
        ....###.........
        ....##..........
        ....###.........
        """,
    'TRUCK': """
        ..##############################................
        .#0############################0#..########.....
        .##0###0######0######0######0##0#..#000000##....
        .##0###0######0######0######0##0#..#0000000##...
        .##0###0######0######0######0##0#..#00000000##..
        .##0###0######0######0######0##0#..############.
        .##0###0######0######0######0##0#.##########00##
        .################################.##0##########.
        0000000000000000000000000000000000000000000000##
        ..#0.0##0..0##0.############0##0.0#######0##0.##
        ....0#00#00#00#0..........0#00#0.......0#00#0...
        .....0##0..0##0............0##0.........0##0....
        """,
    'TANK': """
        ........#####...................
        ......##0####0#.................
        .....#############..............
        ....###0#########0##############
        ....############################
        ....####0########0..............
        .############################...
        ##0#########################0##.
        ################################
        #00000000000000000000000000000#.
        .#0##00##00##00##00##00##00##0#.
        ..############################..
        """,
    'MINE': """
        ......####......
        ....##0000##....
        ..############..
        .##0##0##0##0##.
        ................
        """,
}
H_MEN = {
    'SPR_SPECIAL': ("""
        .##..###........
        .##.#####.......
        ..##.0##........
        ...#####........
        ....0######.....
        ....####..##....
        .....###........
        ....##.##.......
        ...##...##......
        ..##.....##.....
        """, """
        ................
        ......###.......
        .....#####......
        ################
        #000000000000000
        .####0##########
        ..###.##........
        ..#######.......
        .##...###.......
        ###....####.....
        """),
    'SPR_PRONE': ("""
        ............###.........
        ............0###........
        .....########0##########
        ..############.##.......
        ###.####................
        """,),
}
H_BODIES = ("""
    ................................
    ................................
    .........................##.....
    ......###..############..###....
    ...####.##############..........
    ...#......#########.###.........
    ..............#.#.#...#.........
    ...........#.#.#.#.#............
    ................................
    ................................
    ................................
    """, """
    ................................
    ........###.....................
    ........###............#........
    ...........#############.###....
    .............###########....##..
    ..........####.####.............
    .......#.#.#.#.#.#..............
    .........#.#.#..................
    ................................
    ................................
    ................................
    """, """
    ................................
    ................................
    ................................
    ........#..........###..........
    ..###.##.############.####......
    ......#.######.#####.#..........
    ...#.#.#.#.#.#.#.#.#.#.#........
    .....#.#...#.#.#..#.#...........
    ................................
    ................................
    ................................
    """)
H_WRECK = """
    ............#...................................
    ...........##.........#.........................
    ..........##.#.......##.........#...............
    .....#...##..#..#...##.#...#...##...............
    ....##..##.###.##..##..##.##..##..#.............
    ...####.#######.####.#####.####.###..#..........
    ..##.##########.##.#####.#####.#######.##.......
    .####.####.#######.####.####.#####.#####.##.#...
    ####.#####.####.#####.#######.####.######.####.#
    .#.##.##.#.#.##.##.#.##.#.##.##.#.##.#.##.#.#...
    #...#...#...#..#...#...#..#...#...#...#...#..#..
    """


def by_hand(art):
    """Colours and the mask of what is not empty."""
    rows = art.split()
    assert len({len(r) for r in rows}) == 1, [len(r) for r in rows]
    return np.array([[int(c) if c != '.' else 0 for c in r] for r in rows]), np.array([[c != '.' for c in r] for r in rows])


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


def zone_pano(n):
    return panorama() if n == 0 else zone_panorama(ZONES[n][1])


def zone_info(n, pano):
    """71 bytes: views, sniper windows (x0, y0, x1, y1), five colours, name, boss."""
    name, _, shades, road, men, wall = ZONES[n]
    spots = sniper_spots(pano, wall)
    info = list(VIEWS) + [s[i][k] for i in (0, 1) for k in (0, 1) for s in spots]
    info = bytes(info + [*shades, road, men]) + name.encode()
    assert len(info) == 51
    _, half, h, _, hp, wait, mx, my, title = BOSSES[n]
    return info + bytes((half, h, hp, wait, mx, my)) + title.encode()


def zone_blob(n):
    pano = zone_pano(n)
    strip = road(pano, 0)[:SKY_ROWS]
    low, high = strip[:LOW_ROWS].tobytes(), strip[LOW_ROWS:].tobytes() + road(street(pano), 119).tobytes()
    blob = zone_info(n, pano).ljust(256, b'\0') + low.ljust(20 * 256, b'\0') + high.ljust(24 * 256, b'\0')
    blob += (boss_sprite(n) if n else train_cars()).ljust(3 * 256, b'\0')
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
SHAPE_BYTES = 112                # room at $0340, see SHAPES
FILES = {'TOWER': 'tower-v2.png'}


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
    green = lambda p: 1 if lum(p) < 90 else 3
    # Machines on the street stay grey: colour 3 would be green there.
    line = (2.2, 1.9, 1, 1)      # keep the thin dark seams of the machines
    # Result 0 black, 1 shadow, 2 body, 3 light; see shade().
    street_grey = lambda p: 0 if lum(p) < 55 else 1 if lum(p) < 100 else 2 if lum(p) < 165 else 3
    air = lambda p: 1 if lum(p) < 60 else 2 if lum(p) < 95 else 3
    # Aircraft: a dark belly, a body the players tint blue and a lit upper edge.
    metal = lambda p: 1 if lum(p) < 62 else 2 if lum(p) < 150 else 3
    edge = (1, 1.1, 1, 1.35)
    s = {
        'SOL_0': small('infantry/00.png', 5, 10, 8, 10, green, 1),
        'SOL_1': small('infantry/02.png', 5, 10, 8, 10, green, 1),
        'SOL_FLIP': small('infantry/04.png', 5, 10, 8, 10, green, 1, flip=True),
        'HELI_0': small('helicopter-v2/00.png', 16, 12, 16, 12, metal, flip=True, weight=edge),
        'HELI_1': small('helicopter-v2/02.png', 16, 12, 16, 12, metal, flip=True, weight=edge),
        'BOMBER_0': small('bomber/00.png', 28, 12, 28, 12, metal, weight=edge),
        'BOMBER_1': small('bomber/01.png', 28, 12, 28, 12, metal, weight=edge),
        'PLANE_0': small('aircraft-v2/00.png', 20, 8, 20, 8, metal, weight=edge),
        'PLANE_1': small('aircraft-v2/01.png', 20, 8, 20, 8, metal, weight=edge),
        'PARA_0': small('paratrooper/00.png', 8, 12, 8, 12, air),
        'PARA_1': small('paratrooper/02.png', 8, 12, 8, 12, air),
        'TOWER': small('tower-v2.png', 14, 28, 16, 28, street_grey, 1, weight=line),
    }
    for name, art in HAND.items():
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


def shapes(drawn):
    """Players over whatever is up in the air. Twelve lines each; tables share empty lines."""
    men = {'SOL0': drawn['SOL_0'] == 3, 'SOL1': drawn['SOL_1'] == 3, 'SNIPER': drawn['SOL_0'][:9] == 3}
    for n in '01':
        men['PARA' + n] = drawn['PARA_' + n] == 2
    air = {'HELI0': ('HELI_0', 'helicopter-v2/00.png', 2), 'HELI1': ('HELI_1', 'helicopter-v2/02.png', 2),
           'PLANE': ('PLANE_0', 'aircraft-v2/00.png', 2), 'BOMBER': ('BOMBER_0', 'bomber/00.png', 4)}
    air = {n: tint(drawn[d], SOLID[f], k) for n, (d, f, k) in air.items()}
    air['DRONE'] = tint(*by_hand(DRONE), 2)
    table, at = bytes(1), {}            # number 0 means none
    for n in ('SOL0', 'SOL1', 'SNIPER', 'PARA0', 'PARA1', 'HELI0', 'HELI1', 'PLANE', 'DRONE', 'BOMBER'):
        bits = men[n] if n in men else air[n]
        rows = np.packbits(np.vstack([bits, np.zeros((12 - len(bits), 8), bool)]), axis=1).tobytes()
        lap = next(k for k in range(12, -1, -1) if table[1:].endswith(rows[:k]))
        at[n] = len(table) - lap
        table += rows[lap:]
    return table, at


def build():
    src = (ART / 'base.inc').read_text().replace('tools/export_stage1_inc.py', 'tools/gr15.py')
    src = re.sub(r'  BG_STRIDE = .*\n  BG_H .*\n', f'  PANO_WB   = {STRIP_WB};   {{ 352 px of panorama }}\n'
                 f'  PANO_ROWS = {SKY_ROWS};\n  PANO_LOW  = {LOW_ROWS};   {{ rows kept in the program, the rest is under the ROM }}\n'
                 f'  STREET_ROWS = {STREET_ROWS};\n@TABLES@', src)
    # One table per blast colour set, six phases of 36 bytes each.
    src = re.sub(r'  SPR_CAR_[DM]:[^;]*;\n?', '', src)
    src = re.sub(r'CAR_H     = 14;.*', 'CAR_H     = 24;', src)
    src = re.sub(r'  SPR_EXP_\d_[DM]:[^;]*;\n?', '', src)
    phases = [explosion(n, 12, 12) for n in range(6)]
    exp = {'SPR_EXPA_D': phases}     # the game derives the street set, see StreetBlasts
    exp = {k: b''.join(pack(q).tobytes() for q in v) for k, v in exp.items()}
    exp['SPR_EXP_M'] = b''.join(pack(np.where(keyline(q), 0, 3)).tobytes() for q in phases)
    src = src.rstrip() + '\n\n' + ''.join(
        f'  {k}: array[0..{len(v) - 1}] of Byte = (\n    ' + ',\n    '.join(
            ', '.join(f'${b:02X}' for b in v[i:i + 16]) for i in range(0, len(v), 16)) + '\n  );\n\n' for k, v in exp.items())
    for name, art in (('BODY_ART', b''.join(bits(a)[0].tobytes() for a in H_BODIES)), ('WRECK_ART', bits(H_WRECK)[0].tobytes())):
        src += f'  {name}: array[0..{len(art) - 1}] of Byte = ({", ".join(map(str, art))});\n\n'
    ink, solid = by_hand(SMOKE)
    smoke = pack(ink).tobytes() + pack(np.where(solid, 0, 3)).tobytes()
    src += f'  SPR_SMOKE: array[0..{len(smoke) - 1}] of Byte = ({", ".join(map(str, smoke))});\n\n'
    for name, arts in (('SPR_SPECIAL', SPECIAL), ('SPR_DRONE', (DRONE,)), ('SPR_PRONE', (PRONE,))):
        data = b''
        for k, art in enumerate(arts):
            if name in H_MEN:
                a, b = bits(H_MEN[name][k], True)
                data += a.tobytes() + b.tobytes()
                continue
            ink, solid = by_hand(art)
            cover = keyline(ink + solid) if name == 'SPR_DRONE' else solid      # men have no black frame
            data += pack(ink).tobytes() + pack(np.where(cover, 0, 3)).tobytes()
        src += f'  {name}: array[0..{len(data) - 1}] of Byte = ({", ".join(map(str, data))});\n\n'
    # Sniper: black recess, the man, his rifle, a ledge; the last column is the flash.
    man = np.zeros((11, 12), int)
    man[1:10, :8] = sprites()['SOL_0'][:9]
    man[4, 6:8] = 3
    man[3, 8] = man[4, 9] = 3
    man[10, :8] = 2
    data = pack(man).tobytes() + bytes((0, 0, 255)) * 11
    src += f'  SPR_SNIPER: array[0..{len(data) - 1}] of Byte = ({", ".join(map(str, data))});\n\n'
    pat = r'\b(BG_BERLIN_DATA|SPR_\w+_[DM]):\s*array\[0\.\.\d+\]([^=]*)=\s*\((.*?)\);'
    old = {k: bytes(int(v, 16) for v in re.findall(r'\$([0-9A-Fa-f]{2})', body))
           for k, _, body in re.findall(pat, src, re.S)}
    assets = dict(old)
    pano = panorama()
    strip = road(pano, 0)[:SKY_ROWS]
    assets['BG_BERLIN_DATA'] = strip[:LOW_ROWS].tobytes()
    info = ', '.join(map(str, zone_info(0, pano)))
    src = src.replace('@TABLES@', f'  ZONE_SECTORS = {ZONE_SECTORS};\n'
                      '  { eight views, sniper windows, five colours, name, boss; the disk loader replaces it }\n'
                      f'  ZONE_INFO: array[0..70] of Byte = ({info});\n')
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
        body = q + SOLID.get(name, SOLID[FILES['TOWER']] if name == 'TOWER' else 0)
        key_ = keyline(body)
        if name.startswith(('HELI', 'PLANE', 'BOMBER')):      # no black frame in front of a bright sky
            key_ = thin_line(body > 0, name.startswith('HELI'))
        if name.startswith(('SOL', 'PARA')):
            key_ = body > 0
        assets[key[:-1] + 'M'] = pack(np.where(key_, 0, 3)).tobytes()
        if name in H_ART:
            a, b = bits(H_ART[name], 'SOL' in name)
            assert a.tobytes().__len__() == len(assets[key]), (name, a.shape)
            assets[key], assets[key[:-1] + 'M'] = a.tobytes(), b.tobytes()

    def emit(m):
        data = assets[m[1]]
        lines = [', '.join(f'${v:02X}' for v in data[i:i + 16]) for i in range(0, len(data), 16)]
        return f'{m[1]}: array[0..{len(data) - 1}]{m[2]}= (\n    ' + ',\n    '.join(lines) + '\n  );'
    (ROOT / 'src/generated/stage1_assets.inc').write_text(re.sub(pat, emit, src, flags=re.S))
    columns = lambda group: b''.join(part[2].T.tobytes() for part in group)
    players = columns(cabs[:1] + legs)
    tilted = columns(cabs[1:])
    assert len(players) == 720 and len(tilted) == 216
    high = players + strip[LOW_ROWS:].tobytes() + road(street(pano), 119).tobytes()
    assert len(high) == 720 + (SKY_ROWS - LOW_ROWS) * STRIP_WB + STREET_ROWS * 40 == 6808
    high += tilted                   # goes to $1E88
    high += table.ljust(SHAPE_BYTES, b'\0')     # goes to $0340
    (ROOT / 'assets_bin/train.bin').write_bytes(train_cars())      # goes to $9800
    (ROOT / 'assets_bin/high_ram.bin').write_bytes(high)
    (ROOT / 'assets_bin/campaign.bin').write_bytes(b''.join(map(zone_blob, range(len(ZONES)))))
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
    import pictures
    (ROOT / 'assets_bin/pictures.bin').write_bytes(pictures.blob())
