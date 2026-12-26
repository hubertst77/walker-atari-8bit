#!/usr/bin/env python3
"""No two variables with a fixed address may share a byte (one did: the best score and a splash)."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
SIZE = {'Byte': 1, 'Word': 2, 'SmallInt': 2}
used, count = {}, 0
for file in ('src/walker.pas', 'src/wsound.pas'):
    text = (ROOT / file).read_text()
    limits = {m[1]: int(m[2]) for m in re.finditer(r'^\s*(MAX_\w+)\s*=\s*(\d+);', text, re.M)}
    for m in re.finditer(r'^\s*(\w+):\s*(?:array\[0\.\.([\w-]+)\] of )?(Byte|Word|SmallInt) absolute \$([0-9A-F]+)', text, re.M):
        last = eval(m[2], {}, limits) if m[2] else 0
        start = int(m[4], 16)
        if 0xD000 <= start < 0xD800 or 0x200 <= start < 0x300:
            continue
        count += 1
        for a in range(start, start + (last + 1) * SIZE[m[3]]):
            assert a not in used, f'${a:04X}: {m[1]} and {used[a]}'
            used[a] = m[1]
print(f'[PASS] {count} variables with fixed addresses, no byte used twice')

# Both halves of the display interrupt vector may change only while that interrupt is off: once
# the game froze, because the interrupt came between them.
text = re.sub(r'[;{].*', '', (ROOT / 'src/walker.pas').read_text())
safe = (r'lda #\$40\s+sta \$D40E\s+lda #<\S+\s+sta \$0200\s+lda #>\S+\s+sta \$0201\s+lda #\$C0\s+sta \$D40E')
found = len(re.findall(safe, text))
assert found == len(re.findall(r'sta \$0200', text)) == len(re.findall(r'sta \$0201', text)) == 3, found
assert 'VDSLST' not in text.upper()
print(f'[PASS] interrupt vector: {found} changes, each with the interrupt off')
