"""Pack native 160x144 ANTIC E maps. Regenerate the maps with node tools/posters.js."""
import numpy as np
import gr15

def picture(name):
    rows = (gr15.ART / (name + '.map')).read_text().splitlines()
    q = np.array([[int(v) for v in row] for row in rows], dtype=np.uint8)
    assert q.shape == (144, 160) and q.max() <= 3
    assert 3 not in q[129:]  # DLI remaps white to red below the street
    return q

def title():
    return picture('title')

def victory():
    return picture('victory')

def blob():
    out = bytearray()
    for q in (title(), victory()):
        raw = gr15.pack(q).tobytes()
        out += raw[:4080].ljust(4096, b'\0') + raw[4080:].ljust(1792, b'\0')
    assert len(out) == 46*256
    return bytes(out)

if __name__ == '__main__':
    (gr15.ROOT / 'assets_bin/pictures.bin').write_bytes(blob())
