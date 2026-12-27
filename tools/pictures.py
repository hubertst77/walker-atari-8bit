"""Pack native 160x144 ANTIC E maps. title comes from node tools/posters.js,
victory and the four zones are copies of art/codex/screens."""
import numpy as np
import gr15

def picture(name):
    rows = (gr15.ART / (name + '.map')).read_text().splitlines()
    q = np.array([[int(v) for v in row] for row in rows], dtype=np.uint8)
    assert q.shape == (144, 160) and q.max() <= 3
    assert 3 not in q[129:]  # DLI remaps white to red below the street
    return q

HUD = 0xB800
# map, colours 1 and 2 (3 is always $0E), texts: row and column in the panel. The score follows
# the last text of the first two pictures, the others get PRESS FIRE
# from the game in place of LOADING, which the first two have to wipe out.
PICTURES = (
    ('title', 0x24, 0x86, ((3, 1, 'PRESS FIRE'), (10, 1, 'STICK LEFT/RIGHT OR D - LEVEL'), (17, 1, 'STICK - AIM/FIRE'.ljust(27) + 'Z/X - WALK'), (3, 28, 'BEST '))),
    ('victory', 0x92, 0x98, ((17, 16, ' ' * 7), (14, 15, 'PRESS FIRE'), (4, 10, 'FINAL SCORE '))),
    ('berlin', 0x82, 0x16, ((6, 14, 'BERLIN 1944'),)),
    ('los_angeles', 0x64, 0x58, ((6, 12, 'LOS ANGELES 2019'),)),
    ('bliski_wschod', 0x22, 0x18, ((6, 14, 'MIDDLE EAST'),)),
    ('war_2420', 0x94, 0x9A, ((6, 16, 'WAR 2420'),)),
)
PAGES = 23


def blob():
    """23 pages each. The rest of the last page behind the picture has the colours and the texts."""
    out = bytearray()
    for name, dark, light, texts in PICTURES:
        raw = gr15.pack(picture(name)).tobytes()
        words = bytes((dark, light))
        for row, col, text in texts:
            assert col + len(text) <= 40
            words += (HUD + 40 * row + col).to_bytes(2, 'little') + text.encode() + b'\0'
        words += bytes(2)
        assert len(words) <= 112, name
        out += raw[:4080].ljust(4096, b'\0') + raw[4080:] + words.ljust(112, b'\0')
    assert len(out) == len(PICTURES) * PAGES * 256
    return bytes(out)

if __name__ == '__main__':
    (gr15.ROOT / 'assets_bin/pictures.bin').write_bytes(blob())
