#!/usr/bin/env python3
"""Check data/gita.json: counts, fields, transliteration round-trip, and a
cross-check of every verse against a second Sanskrit source
(vedicscriptures/bhagavad-gita-data on GitHub, fetched on demand).

Usage: python3 tools/dataset/check_dataset.py [--no-network]
Exits non-zero on any failure. Known, reviewed reading differences are listed
in ACCEPTED_DIFFERENCES.
"""
import concurrent.futures as cf
import difflib
import json
import re
import sys
import urllib.request
from pathlib import Path

from indic_transliteration import sanscript

ROOT = Path(__file__).resolve().parents[2]
EXPECTED = [47, 72, 43, 42, 29, 47, 30, 28, 34, 42, 55, 20, 34, 27, 20, 24, 28, 78]

# Verses where the two sources differ and we keep the primary text on purpose.
ACCEPTED_DIFFERENCES = {
    "1.19": "व्यनुनादयन् (vs variant ऽभ्यनुनादयन्)",
    "2.64": "वियुक्तैस्तु (Gita Press) vs विमुक्तैस्तु",
    "5.8": "second source typo शृंवन्",
    "6.35": "चलम् अभ्यासेन: spelling of final m only",
    "8.7": "असंशयम् (Gita Press) vs असंशयः",
    "8.9": "second source typo अणोरणीयंसम्",
    "8.12": "second source typo मूध्न्या",
    "8.24": "second source typo जोतिः",
    "11.46": "spelling of final m only",
    "12.2": "sandhi of visarga only",
    "12.6": "second source typo मत्परः",
    "14.23": "इत्येव (Shankara) vs इत्येवं (some editions): scholar to confirm",
    "15.3": "spelling of final m only",
    "15.17": "second source typo उधाहृतः",
    "16.19": "second source typo क्रुरान्",
    "17.11": "second source typo अफलांक्षिभिः",
    "18.68": "य इमं (Gita Press) vs य इदं",
}


def norm(t):
    t = re.sub(r"\(or[^)]*\)|\(var[^)]*\)", "", t)
    t = re.sub(r"[।॥|.\d०-९\-\sऽ़‌‍]", "", t)
    t = re.sub(r"(श्रीभगवानुवाच|अर्जुनउवाच|सञ्जयउवाच|संजयउवाच|धृतराष्ट्रउवाच)", "", t)
    t = re.sub(r"[ङञणनम]्(?=[क-ह])", "ं", t)
    t = re.sub(r"म्$", "ं", t)
    return t.replace("ॄ", "ृ")


def besant_sanskrit(block):
    """Keep only the Devanagari lines after the last line of English."""
    lines = block.split("\n")
    last_latin = max((i for i, l in enumerate(lines) if re.search(r"[A-Za-z]", l)), default=-1)
    return "\n".join(lines[last_latin + 1:])


def fetch(ch, v):
    url = ("https://raw.githubusercontent.com/vedicscriptures/bhagavad-gita-data/main/"
           f"slok/bhagavadgita_chapter_{ch}_slok_{v}.json")
    return json.load(urllib.request.urlopen(url, timeout=30))


def main():
    errors = []
    data = json.loads((ROOT / "data" / "gita.json").read_text("utf-8"))
    verses = data["verses"]
    ids = [v["id"] for v in verses]
    if len(ids) != len(set(ids)):
        errors.append("duplicate ids")
    std = [v for v in verses if not v["extra"]]
    print(f"verses: {len(std)} standard + {len(verses) - len(std)} extra")
    if len(std) != 700:
        errors.append(f"expected 700 standard verses, got {len(std)}")
    for i, n in enumerate(EXPECTED, 1):
        got = sorted(v["verse"] for v in std if v["chapter"] == i)
        if got != list(range(1, n + 1)):
            errors.append(f"chapter {i}: verses {got[:3]}..{got[-3:]} (expected 1..{n})")
        if data["chapters"][i - 1]["verse_count"] != n:
            errors.append(f"chapter {i}: verse_count mismatch")
    for v in verses:
        for f in ("devanagari", "bengali", "iast", "speaker"):
            if not v.get(f):
                errors.append(f"{v['id']}: empty {f}")
        if not v["devanagari"].endswith("॥"):
            errors.append(f"{v['id']}: no closing double danda")
        # IAST must round-trip to the same Devanagari letters
        back = sanscript.transliterate(v["iast"].replace("m̐", "~"), sanscript.IAST, sanscript.DEVANAGARI)
        if norm(back) != norm(v["devanagari"]):
            errors.append(f"{v['id']}: IAST round-trip differs")

    # Besant's English must sit under the same Sanskrit verse as ours
    sys.path.insert(0, str(Path(__file__).parent))
    from build_dataset import parse_besant
    weak = []
    for ch in range(1, 19):
        b = parse_besant(ch)
        for v in (x for x in verses if x["chapter"] == ch):
            n = v["verse"] + 1 if ch == 13 else v["verse"]
            ratio = difflib.SequenceMatcher(None, norm(v["devanagari"]), norm(besant_sanskrit(b[n][0])), autojunk=False).ratio()
            if ratio < 0.6:
                weak.append((v["id"], round(ratio, 2)))
    print(f"Besant alignment: {len(verses)} verses, {len(weak)} weak matches {weak[:10]}")
    if weak:
        errors.append("Besant English may be under the wrong verse")

    if "--no-network" not in sys.argv:
        src_ids = []
        for v in verses:  # map back to the second source's numbering (ch 13 counts the extra verse)
            n = v["verse"] + 1 if v["chapter"] == 13 else v["verse"]
            src_ids.append((v["chapter"], n))
        with cf.ThreadPoolExecutor(16) as ex:
            other = list(ex.map(lambda a: fetch(*a), src_ids))
        speaker_map = {"धृतराष्ट्र": "dhritarashtra", "सञ्जय": "sanjaya", "संजय": "sanjaya",
                       "अर्जुन": "arjuna", "श्रीभगवान्": "krishna"}
        diffs = 0
        for v, o in zip(verses, other):
            sp = speaker_map.get(o.get("speaker", "").strip())
            if sp and sp != v["speaker"]:
                errors.append(f"{v['id']}: speaker {v['speaker']} vs second source {sp}")
            a, b = norm(v["devanagari"]), norm(o["slok"])
            if a != b:
                diffs += 1
                if v["id"] not in ACCEPTED_DIFFERENCES:
                    sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
                    ops = [(a[i1:i2], b[j1:j2]) for t, i1, i2, j1, j2 in sm.get_opcodes() if t != "equal"]
                    errors.append(f"{v['id']}: differs from second source {ops[:3]}")
        print(f"cross-check: {len(verses)} verses compared, {diffs} reviewed differences "
              f"({len(ACCEPTED_DIFFERENCES)} accepted)")

    for e in errors:
        print("FAIL", e)
    print("OK" if not errors else f"{len(errors)} problems")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
