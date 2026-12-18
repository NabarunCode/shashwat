"""Gives the bundled Hind Siliguri fonts the Bengali digits of Noto Sans Bengali.

Why (D69, 18 Dec 2026): Hind Siliguri draws the digit ১ short and hooked in
Regular and SemiBold, so "১১%" or "২.১১" looked like the ১ came from a
smaller font. Noto Sans Bengali's digits are the familiar Kolkata shapes, all
one height, and tabular (one width), so a running percentage does not jitter.

Only the ten digit glyphs (U+09E6 to U+09EF) change. Every letter stays Hind
Siliguri. The Noto digits are scaled so that ৪ has the same height as Hind
Siliguri's own ৪, so the digits sit at the same size as the text around them.
Both fonts are under the SIL Open Font License 1.1 and neither reserves a
font name, so a merged copy may be bundled; see assets/fonts/OFL-*.txt.

Run from the repo root on the ORIGINAL Hind Siliguri files (not the patched
ones in assets/fonts), with the Noto Sans Bengali 3.011 static TTFs from
github.com/notofonts/notofonts.github.io (fonts/NotoSansBengali/hinted/ttf):

    python3 tools/fonts/patch_bengali_digits.py HIND_DIR NOTO_DIR OUT_DIR

Needs fonttools (pip install fonttools).
"""

import sys
from pathlib import Path

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables import ttProgram

WEIGHTS = ["Regular", "SemiBold", "Bold"]
DIGITS = range(0x09E6, 0x09F0)
REFERENCE = 0x09EA  # ৪: plain shape, full digit height in both fonts


def height(font: TTFont, cp: int) -> float:
    gs = font.getGlyphSet()
    pen = BoundsPen(gs)
    gs[font.getBestCmap()[cp]].draw(pen)
    _, y0, _, y1 = pen.bounds
    return y1 - y0


def patch(hind_path: Path, noto_path: Path, out_path: Path) -> None:
    hind = TTFont(hind_path)
    noto = TTFont(noto_path)
    if hind["head"].unitsPerEm != noto["head"].unitsPerEm:
        raise SystemExit("units per em differ")
    scale = height(hind, REFERENCE) / height(noto, REFERENCE)
    hind_cmap = hind.getBestCmap()
    noto_cmap = noto.getBestCmap()
    noto_glyphs = noto.getGlyphSet()
    for cp in DIGITS:
        name = hind_cmap[cp]
        pen = TTGlyphPen(None)
        noto_glyphs[noto_cmap[cp]].draw(TransformPen(pen, (scale, 0, 0, scale, 0, 0)))
        glyph = pen.glyph()
        glyph.program = ttProgram.Program()
        glyph.program.fromBytecode(b"")
        hind["glyf"][name] = glyph
        advance, _ = noto["hmtx"][noto_cmap[cp]]
        glyph.recalcBounds(hind["glyf"])
        hind["hmtx"][name] = (round(advance * scale), glyph.xMin)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    hind.save(out_path)
    print(f"{out_path.name}: digits from {noto_path.name}, scale {scale:.3f}")


def main() -> None:
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    hind_dir, noto_dir, out_dir = (Path(a) for a in sys.argv[1:])
    for w in WEIGHTS:
        patch(
            hind_dir / f"HindSiliguri-{w}.ttf",
            noto_dir / f"NotoSansBengali-{w}.ttf",
            out_dir / f"HindSiliguri-{w}.ttf",
        )


if __name__ == "__main__":
    main()
