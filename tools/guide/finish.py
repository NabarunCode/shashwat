#!/usr/bin/env python3
"""Turns build/guide/*.png into docs/guide/img/*.jpg, with numbered marks.

Run after `flutter test tools/guide/pictures_test.dart`. Needs Pillow.
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SRC, OUT = ROOT / "build/guide", ROOT / "docs/guide/img"
SCALE = 2  # the pictures are rendered at two pixels per dp
R = 18
FONT = ImageFont.truetype(str(ROOT / "assets/fonts/Hind-Bold.ttf"), 24)
RED, WHITE = (190, 24, 60), (255, 255, 255)


def mark(draw, n, box, size):
    """A numbered dot on [box], clear of its icon and of its neighbours.

    Buttons and small cards carry it on the middle of their top edge. Lines of
    text and rows as wide as the page have it in the margin at their left, level
    with their first line.
    """
    left, top, right, bottom = (v * SCALE for v in box)
    if right - left < 300 * SCALE and bottom - top >= 40 * SCALE:
        x, y = (left + right) / 2, top
    else:
        x, y = left - R - 3, min((top + bottom) / 2, top + 18 * SCALE)
    x = min(max(x, R + 3), size[0] - R - 3)
    y = min(max(y, R + 3), size[1] - R - 3)
    draw.ellipse([x - R, y - R, x + R, y + R], fill=RED, outline=WHITE, width=3)
    draw.text((x, y + 2), n, font=FONT, fill=WHITE, anchor="mm")


OUT.mkdir(parents=True, exist_ok=True)
for png in sorted(SRC.glob("*.png")):
    img = Image.open(png).convert("RGB")
    draw = ImageDraw.Draw(img)
    marks = json.loads(png.with_suffix(".json").read_text())
    cut = marks.pop("cut", None)
    for n, box in marks.items():
        mark(draw, n, box, img.size)
    if cut:  # a row only test builds have
        top, bottom = (int(v * SCALE) for v in cut)
        rest = img.crop((0, min(bottom, img.height), *img.size))
        joined = Image.new("RGB", (img.width, top + rest.height))
        joined.paste(img, (0, 0))
        if rest.height:
            joined.paste(rest, (0, top))
        img = joined
    img.save(OUT / f"{png.stem}.jpg", quality=82)
print(len(list(OUT.glob("*.jpg"))), "pictures in", OUT)
