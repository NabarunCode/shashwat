"""Adds the word timings of re-recorded files next to the old ones (D107).

  python3 tools/audio/word_times/add_takes.py report.json AUDIO_DIR [lang]

report.json comes from tools/audio/bengali/full.py: for each verse
`best.times` is [[start of each word ..., end], why], in hundredths of a
second, measured on the finished file. AUDIO_DIR holds the files as
CC/C.V.opus. The timings go under `<lang>+` in assets/data/word_times.json,
so words light up with the old file and with the new one.

Stops, changing nothing, if a verse has no trusted timing, the number of
words is not the Plain text's, the starts do not rise, or two takes of a verse
have the same size (the app tells them apart by size). Once every phone has
the new files, `<lang>+` can take the place of `<lang>`.
"""
import json
import os
import sys

ASSET = 'assets/data/word_times.json'
report, audio = json.load(open(sys.argv[1])), sys.argv[2]
lang = sys.argv[3] if len(sys.argv) > 3 else 'bn'
gita = json.load(open('data/gita.json'))
times = json.load(open(ASSET))
out, bad = {}, []
for v in gita['verses']:
    vid = v['id']
    text = ((v.get('translations') or {}).get(lang) or {}).get('plain')
    if not text or vid not in report:
        continue
    path = f"{audio}/{int(vid.split('.')[0]):02d}/{vid}.opus"
    size = os.path.getsize(path)
    t, why = report[vid]['best']['times'] or (None, 'no timing')
    if why or not t:
        bad.append(f'{vid}: {why}')
    elif len(t) != len(text.split()) + 1:
        bad.append(f'{vid}: {len(t) - 1} times for {len(text.split())} words')
    elif any(b <= a for a, b in zip(t, t[1:])):
        bad.append(f'{vid}: order')
    elif times[lang].get(vid, [0])[0] == size:
        bad.append(f'{vid}: both takes are {size} bytes')
    else:
        out[vid] = [size] + t
print(f'{lang}+: {len(out)} verses' + (f'; not usable: {bad}' if bad else ''))
if bad:
    sys.exit(1)
times[lang + '+'] = out
with open(ASSET, 'w') as f:
    json.dump(times, f, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
