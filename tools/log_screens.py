"""Prints the emulator screenshots into the job log as small JPEGs (base64).

Claude's cloud sessions can read Actions logs but not download artifacts, so
this lets the screenshots be reviewed from a session. People should use the
run's artifact, which has the full-size PNGs.

Usage: python3 tools/log_screens.py build/emulator/<device-name> [width, 540]
Each line: SHOT <name> <part>/<parts> <base64 chunk>
"""
import base64
import io
import pathlib
import sys

from PIL import Image

root = pathlib.Path(sys.argv[1])
WIDTH = int(sys.argv[2]) if len(sys.argv) > 2 else 540
files = sorted(root.glob("screens/*.png")) + sorted(root.glob("phone-*.png"))
for f in files:
    img = Image.open(f).convert("RGB")
    if img.width > WIDTH:
        img = img.resize((WIDTH, round(img.height * WIDTH / img.width)))
    buf = io.BytesIO()
    img.save(buf, "JPEG", quality=72)
    data = base64.b64encode(buf.getvalue()).decode()
    parts = [data[i : i + 6000] for i in range(0, len(data), 6000)]
    for i, p in enumerate(parts, 1):
        print(f"SHOT {f.stem} {i}/{len(parts)} {p}")
print(f"{len(files)} screenshots printed")
