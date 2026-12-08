"""Merge Hindi and Bengali Plain meanings into data/translations.

Input: a text file of lines "id|hindi|bengali" (one verse per line, written
from the Sanskrit for Shashwat, D22). Writes hi_shashwat.json and
bn_shashwat.json, keeping verses already there.

Run: python3 tools/dataset/merge_hi_bn.py chapter.txt
"""
import json
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "data" / "translations"
ABOUT = {
    "hi": "Shashwat's own Hindi (Plain), written from the Sanskrit. Draft, pending scholar review. CC0.",
    "bn": "Shashwat's own Bengali (Plain, Kolkata style), written from the Sanskrit. Draft, pending scholar review. CC0.",
}


def load(lang):
    p = OUT / f"{lang}_shashwat.json"
    if p.exists():
        return json.loads(p.read_text("utf-8"))
    return {"_about": ABOUT[lang], "verses": {}}


def order(vid):
    c, v = vid.split(".")
    return int(c) * 1000 + int(v)


def main(path):
    data = {"hi": load("hi"), "bn": load("bn")}
    n = 0
    for line in Path(path).read_text("utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        vid, hi, bn = (s.strip() for s in line.split("|"))
        assert "—" not in hi + bn, f"em dash in {vid}"
        for lang, text in (("hi", hi), ("bn", bn)):
            data[lang]["verses"][vid] = {"plain": text, "status": "draft"}
        n += 1
    for lang, d in data.items():
        d["verses"] = dict(sorted(d["verses"].items(), key=lambda kv: order(kv[0])))
        (OUT / f"{lang}_shashwat.json").write_text(
            json.dumps(d, ensure_ascii=False, indent=1) + "\n", "utf-8")
    print(f"merged {n} verses; hi has {len(data['hi']['verses'])}")


if __name__ == "__main__":
    main(sys.argv[1])
