#!/usr/bin/env python3
"""Title and victory pictures, 160x144 in four colours, from the art of the HTML version.

Colour 3 is red from row 129 on (the blood band of the game), so nothing white may
stand there. Each picture takes 16 + 7 sectors, see ShowPicture in walker.pas."""
import numpy as np
from PIL import Image
import gr15

H = 144
GLYPHS = {   # 5x7, drawn heavy
    'A': '01110 11011 11011 11111 11011 11011 11011', 'C': '01111 11011 11000 11000 11000 11011 01111',
    'E': '11111 11000 11000 11110 11000 11000 11111', 'I': '11111 00100 01110 01110 01110 00100 11111',
    'K': '11011 11011 11110 11100 11110 11011 11011', 'L': '11000 11000 11000 11000 11000 11000 11111',
    'M': '10001 11011 11111 11111 10101 10001 10001', 'N': '11001 11101 11111 11111 11011 11011 11001',
    'O': '01110 11011 11011 11011 11011 11011 01110', 'P': '11110 11011 11011 11110 11000 11000 11000',
    'R': '11110 11011 11011 11110 11100 11110 11011', 'S': '01111 11000 11110 01111 00011 00011 11110',
    'T': '11111 01110 00100 00100 00100 00100 00100', 'W': '10101 10101 10101 10101 11111 11111 01010',
}


def put(q, art, x, y):
    """Classes -1 are transparent."""
    h, w = art.shape
    y0, x0 = max(0, -y), max(0, -x)
    y1, x1 = min(h, q.shape[0] - y), min(w, q.shape[1] - x)
    if y1 <= y0 or x1 <= x0:
        return
    part = art[y0:y1, x0:x1]
    box = q[y + y0:y + y1, x + x0:x + x1]
    box[part >= 0] = part[part >= 0]


def robot(head):
    """The robot in its own pixels, 56x72: 0 outline, 2 body, 3 light."""
    out = np.full((72, 56), -1)
    for name, x, y in (('idle', 8, 4), (f'head-{head}', 6, 4)):
        px = np.asarray(Image.open(gr15.HTML / 'walker-v3' / f'{name}.png').convert('RGBA')).astype(int)
        lum = px[..., :3].sum(2)
        art = np.where(px[..., 3] < 128, -1, np.where(lum < 130, 0, np.where(lum < 380, 2, 3)))
        put(out, art, x, y)
    return out


def big(art, sx, sy):
    return art.repeat(sy, 0).repeat(sx, 1)


def word(q, text, x, y, sx, sy, gap):
    """Letters with a light upper half, a body colour below and a dark edge."""
    for ch in text:
        g = np.array([[int(c) for c in row] for row in GLYPHS[ch].split()])
        g = big(g, sx, sy)
        h, w = g.shape
        pad = np.pad(g, 2)
        edge = np.full(pad.shape, -1)
        for dy in range(-2, 3):
            for dx in range(-1, 2):
                edge[np.roll(pad, (dy, dx), (0, 1)) > 0] = 0
        face = np.full(g.shape, -1)
        rows = np.arange(h)[:, None].repeat(w, 1)
        face[g > 0] = np.where(rows < h * .52, 3, 2)[g > 0]
        face[(g > 0) & (rows == int(h * .52) + 1)] = 3      # a scan line between the two halves
        put(q, edge, x - 2, y - 2)
        put(q, face, x, y)
        x += w + gap


def figure(path, sx=1, sy=1, flip=False):
    """An enemy in its own pixels: dark, body and light parts by brightness."""
    im = Image.open(gr15.HTML / 'enemies' / path).convert('RGBA')
    px = np.asarray(im.crop(im.getbbox())).astype(int)
    lum = px[..., 0] * .3 + px[..., 1] * .59 + px[..., 2] * .11
    on = px[..., 3] > 127
    low, high = np.percentile(lum[on], (45, 80))
    art = np.where(on, np.where(lum <= low, 2, 3), -1)
    if flip:
        art = art[:, ::-1]
    art = np.pad(big(art, sx, sy), 2, constant_values=-1)
    near = np.zeros(art.shape, bool)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            near |= np.roll(art, (dy, dx), (0, 1)) >= 0
    return np.where(art < 0, np.where(near, 0, -1), art)


def ground(q, rng, blood):
    q[129:] = 0
    q[129:131] = 1
    for x in range(0, 160, 2):
        for y in range(133, H):
            if rng.random() < .10:
                q[y, x:x + 4] = 1
    if blood:
        for x, w in blood:
            for y in range(129, 137):
                half = int(w * (1 - ((y - 130) / 7) ** 2) ** .5) if y > 130 else w
                j = rng.integers(-2, 3)
                q[y, max(0, x - half + j):x + half + j] = 3


def title():
    rng = np.random.default_rng(5)
    im = Image.open(gr15.ART / 'berlin-route-mono.png').convert('L').crop((100, 0, 420, 192))
    grey = np.asarray(im.resize((160, 178), Image.BOX)).astype(float)[34:]
    q = (grey > 78).astype(int)
    ground(q, rng, [(26, 24), (62, 14)])
    # the squad in front of the machine
    for x, pose in ((2, 0), (24, 2), (48, 0)):
        art = figure(f'infantry/{pose:02d}.png', 1, 2)
        put(q, art, x, 131 - art.shape[0])
    put(q, big(robot(2), 2, 2), 64, -13)
    word(q, 'WALKER', 5, 8, 3, 4, 1)
    return q


def victory():
    rng = np.random.default_rng(9)
    im = Image.open(gr15.ART / 'zones/war-a.png').convert('L').crop((0, 0, 320, 192))
    grey = np.asarray(im.resize((160, 178), Image.BOX)).astype(float)[34:]
    q = (grey > np.percentile(grey, 55)).astype(int)
    ground(q, rng, [(30, 20)])
    tank = figure('tank/00.png', 2, 2)
    put(q, tank, 0, 131 - tank.shape[0])
    put(q, big(robot(2), 2, 2), 67, -13)
    word(q, 'MISSION', 3, 6, 2, 3, 2)
    word(q, 'COMPLETE', 3, 32, 2, 3, 1)
    return q


def blob():
    out = b''
    for q in (title(), victory()):
        p = gr15.pack(q)
        assert p.shape == (H, 40)
        out += p[:102].tobytes().ljust(16 * 256, b'\0') + p[102:].tobytes().ljust(7 * 256, b'\0')
    return out


if __name__ == '__main__':
    (gr15.ROOT / 'assets_bin/pictures.bin').write_bytes(blob())
