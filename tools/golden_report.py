#!/usr/bin/env python3
"""Before/after pictures for changed golden screenshots (D27).

Usage: golden_report.py PAIRS_DIR OUT_DIR IMAGE_BASE_URL TITLE

PAIRS_DIR holds one folder per screen, each with before.png and/or after.png.
For every screen this writes OUT_DIR/<screen>.png: before | after | what
moved (changed pixels in magenta over a faded copy of the new screen), and
OUT_DIR/comment.md, the pull request comment that shows them.
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw

GAP = 12
LABEL = 26


def side_by_side(before, after):
    w = max(i.width for i in (before, after) if i)
    h = max(i.height for i in (before, after) if i)
    blank = Image.new("RGB", (w, h), (235, 235, 235))
    b = before.convert("RGB") if before else blank
    a = after.convert("RGB") if after else blank
    changed = 0
    if before and after and before.size == after.size:
        diff = ImageChops.difference(b, a).convert("L").point(lambda v: 255 if v else 0)
        changed = diff.histogram()[255]
        faded = Image.blend(a, Image.new("RGB", a.size, "white"), 0.7)
        marks = Image.new("RGB", a.size, (230, 0, 160))
        moved = Image.composite(marks, faded, diff)
    else:
        moved = blank
        changed = -1
    canvas = Image.new("RGB", (w * 3 + GAP * 2, h + LABEL), "white")
    draw = ImageDraw.Draw(canvas)
    for i, (title, img) in enumerate(
        [("Before (approved)", b), ("After (this PR)", a), ("What moved", moved)]
    ):
        x = i * (w + GAP)
        draw.text((x + 4, 4), title, fill="black", font_size=17)
        canvas.paste(img, (x, LABEL))
    return canvas, changed, (w * h)


def main():
    pairs, out, base, title = sys.argv[1:5]
    os.makedirs(out, exist_ok=True)
    rows = []
    for name in sorted(os.listdir(pairs)):
        d = os.path.join(pairs, name)
        load = lambda f: Image.open(os.path.join(d, f)) if os.path.exists(os.path.join(d, f)) else None
        before, after = load("before.png"), load("after.png")
        if not before and not after:
            continue
        img, changed, total = side_by_side(before, after)
        img.save(os.path.join(out, f"{name}.png"), optimize=True)
        if not before:
            note = "new screen"
        elif not after:
            note = "removed"
        elif changed < 0:
            note = f"size changed {before.size[0]}x{before.size[1]} to {after.size[0]}x{after.size[1]}"
        else:
            note = f"{changed:,} pixels changed ({100 * changed / total:.2f}%)"
        rows.append((name, note))
    lines = [
        "<!-- ui-guard -->",
        f"### {title}",
        "",
        f"{len(rows)} screen(s). Left: the approved picture. Middle: this PR. "
        "Right: what moved, in magenta.",
        "",
    ]
    for name, note in rows:
        lines += [
            f"<details{' open' if len(rows) <= 6 else ''}><summary><b>{name}</b>: {note}</summary>",
            "",
            f"![{name}]({base}/{name}.png?raw=true)",
            "",
            "</details>",
            "",
        ]
    with open(os.path.join(out, "comment.md"), "w") as f:
        f.write("\n".join(lines))
    print(f"{len(rows)} screen(s) in the report")


if __name__ == "__main__":
    main()
