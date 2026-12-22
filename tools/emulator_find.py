#!/usr/bin/env python3
"""Prints the centre "x y" of the smallest node in a uiautomator dump (read
from stdin) whose text or content-desc contains the given words, or
nothing. Used by tools/emulator_test.sh to press real buttons with adb.
With --exact, the text or content-desc must be exactly the given words."""
import re
import sys
import xml.etree.ElementTree as ET

want = sys.argv[1]
exact = '--exact' in sys.argv[2:]
try:
    root = ET.fromstring(sys.stdin.read())
except ET.ParseError:
    sys.exit(0)
best = None
for node in root.iter('node'):
    label = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    hit = (
        want in ((node.get('text') or ''), (node.get('content-desc') or ''))
        if exact
        else want in label
    )
    if hit:
        m = re.findall(r'\d+', node.get('bounds') or '')
        if len(m) == 4:
            x1, y1, x2, y2 = map(int, m)
            area = (x2 - x1) * (y2 - y1)
            # The smallest node that says it: a parent that merges its
            # children's words would put the tap somewhere else.
            if area > 0 and (best is None or area < best[0]):
                best = (area, (x1 + x2) // 2, (y1 + y2) // 2)
if best:
    print(best[1], best[2])
