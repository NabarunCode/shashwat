"""Builds assets/data/word_times.json from the timing job's output (D82).

  python3 tools/audio/word_times/build.py word-times-en-hi-bn.json

Checks every verse and leaves out any it does not trust, so a wrong word is
never marked (that verse is then read with no mark):
- the words timed must be the Plain text's words, in order (the job
  checks this);
- starts never go backwards and the last word ends within 60 s;
- the recogniser must be fairly sure: mean confidence at least 0.5 and
  under 30% of the words below 0.3.
Prints what it kept and left out per language; exits 1 if more than 5% of
any language is left out. Then run second_pass.py for the Bengali ones (D103).
"""
import json
import sys

src = json.load(open(sys.argv[1]))
gita = json.load(open('data/gita.json'))
plain = {
    (lang, v['id']): ((v.get('translations') or {}).get(lang) or {}).get('plain')
    for v in gita['verses'] for lang in ('en', 'hi', 'bn')
}
out, bad = {}, False
for lang, verses in src.items():
    kept, dropped = {}, []
    for vid, r in verses.items():
        text = plain.get((lang, vid))
        w, p = r.get('w'), r.get('p')
        why = None
        if not w or not text:
            why = r.get('err', 'no timing')
        elif len(w) != len(text.split()):
            why = 'word count'
        elif any(b[0] < a[0] for a, b in zip(w, w[1:])) or w[-1][1] > 6000:
            why = 'order'
        elif sum(p) / len(p) < 0.5 or sum(x < 0.3 for x in p) > 0.3 * len(p):
            why = 'unsure'
        if why:
            dropped.append(f'{vid} ({why})')
            continue
        kept[vid] = [r['b']] + [s for s, _ in w] + [w[-1][1]]
    out[lang] = kept
    total = len(kept) + len(dropped)
    print(f'{lang}: kept {len(kept)} of {total}; left out: {", ".join(dropped) or "none"}')
    if total and len(dropped) > 0.05 * total:
        bad = True
with open('assets/data/word_times.json', 'w') as f:
    json.dump(out, f, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
sys.exit(1 if bad else 0)
