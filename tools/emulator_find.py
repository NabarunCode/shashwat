#!/usr/bin/env python3
"""Prints the centre "x y" of the first node in a uiautomator dump (read
from stdin) whose text or content-desc contains the given words, or
nothing. Used by tools/emulator_test.sh to press real buttons with adb."""
import re
import sys
import xml.etree.ElementTree as ET

want = sys.argv[1]
try:
    root = ET.fromstring(sys.stdin.read())
except ET.ParseError:
    sys.exit(0)
for node in root.iter('node'):
    label = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    if want in label:
        m = re.findall(r'\d+', node.get('bounds') or '')
        if len(m) == 4:
            x1, y1, x2, y2 = map(int, m)
            print((x1 + x2) // 2, (y1 + y2) // 2)
            break
