#!/usr/bin/env python3
"""Close the hole between code and data: close_gap.py build/walker.a65, before MADS runs.

Mad-Pascal keeps the data at the address of an earlier MADS pass when that was less than $120
higher, which leaves up to 287 unused bytes behind the code. Ours needs no such margin."""
import sys

text = open(sys.argv[1]).read()
hold = '(?old_adr - ?adr < $120)'
assert text.count(hold) == 1, 'the compiler has changed, look at the end of walker.a65'
open(sys.argv[1], 'w').write(text.replace(hold, '(?old_adr - ?adr < $0)'))
