"""Times the Bengali verses build.py left out, with a Bengali model (D103).

  pip install torch transformers huggingface_hub numpy   (and ffmpeg)
  python3 tools/audio/word_times/second_pass.py AUDIO_DIR [--test 30]

Run it after build.py, which rewrites the whole file. AUDIO_DIR holds the
meaning files as bn/CC/C.V.opus. Whisper (align.py) loses its place in some
Bengali verses; this uses arijitx/wav2vec2-xls-r-300m-bengali (Apache 2.0)
and finds the best path of the Plain text's own letters through the sound.
Runs on a plain CPU, about 3 s a verse.

A word cannot start in silence, so a start that falls in a pause moves to
the pause's end. Then every verse must pass, or it is left out: starts in
order, no word longer than 3 s, and the voice comes back after each pause
where a word starts (within 0.25 s). Adds what passes to
assets/data/word_times.json; exits 1 if any verse still has no times.
--test N first times N verses that are already in the file, and prints how
far the two methods are apart.
"""
import json
import os
import random
import subprocess
import sys
import unicodedata

import numpy as np
import torch
from huggingface_hub import hf_hub_download
from transformers import Wav2Vec2ForCTC

MODEL = 'arijitx/wav2vec2-xls-r-300m-bengali'
ASSET = 'assets/data/word_times.json'
root = sys.argv[1]
times = json.load(open(ASSET))
bn = times['bn']
plain = {
    v['id']: v['translations']['bn']['plain']
    for v in json.load(open('data/gita.json'))['verses']
}
vocab = json.load(open(hf_hub_download(MODEL, 'vocab.json')))
model = Wav2Vec2ForCTC.from_pretrained(MODEL).eval()
BLANK = model.config.pad_token_id


def path_of(vid):
    return f'{root}/bn/{int(vid.split(".")[0]):02d}/{vid}.opus'


def letters(word):
    w = unicodedata.normalize('NFC', word)
    for a, b in (('\u09af', '\u09df'), ('\u09a1', '\u09dc'), ('\u09a2', '\u09dd')):
        w = w.replace(a + '\u09bc', b)
    return [vocab[c] for c in w if c in vocab]


def best_path(lp, target):
    """Label index of [target] (odd = letter, even = blank) per frame."""
    n = 2 * len(target) + 1
    lab = [BLANK if i % 2 == 0 else target[i // 2] for i in range(n)]
    skip = np.array([i % 2 == 1 and i > 1 and lab[i] != lab[i - 2] for i in range(n)])
    score = np.full(n, -1e9)
    score[:2] = lp[0, lab[:2]]
    back = np.zeros((len(lp), n), int)
    emit = lp[:, lab]
    for t in range(1, len(lp)):
        c = np.stack([
            score,
            np.r_[-1e9, score[:-1]],
            np.where(skip, np.r_[-1e9, -1e9, score[:-2]], -1e9),
        ])
        back[t] = c.argmax(0)
        score = c.max(0) + emit[t]
    s = n - 1 if score[-1] > score[-2] else n - 2
    out = []
    for t in range(len(lp) - 1, -1, -1):
        out.append(s)
        s -= back[t, s]
    return out[::-1]


def pauses(a):
    """(start, end) in hundredths of each silence of 0.18 s or more."""
    n = len(a) // 160
    rms = np.sqrt((a[:n * 160].reshape(n, 160) ** 2).mean(1))
    db = 20 * np.log10(rms + 1e-6)
    quiet, out, start = db < db.max() - 32, [], None
    for i in range(n):
        if quiet[i] and start is None:
            start = i
        elif not quiet[i] and start is not None:
            if i - start >= 18 and start > 0:
                out.append((start, i))
            start = None
    return out


def time_verse(vid):
    raw = subprocess.run(
        ['ffmpeg', '-v', 'error', '-i', path_of(vid), '-ar', '16000', '-ac', '1', '-f', 'f32le', '-'],
        capture_output=True, check=True).stdout
    a = np.frombuffer(raw, np.float32)
    x = torch.tensor((a - a.mean()) / (a.std() + 1e-7))[None]
    with torch.no_grad():
        lp = model(x).logits[0].log_softmax(-1).numpy()
    words = plain[vid].split()
    target, owner = [], []
    for i, w in enumerate(words):
        ls = letters(w)
        if not ls:
            return None, f'no letters in {w}'
        target += ls
        owner += [i] * len(ls)
    cs = len(a) / 160 / len(lp)
    starts, last = {}, 0
    for t, s in enumerate(best_path(lp, target)):
        if s % 2:
            starts.setdefault(owner[s // 2], round(t * cs))
            last = round((t + 1) * cs)
    st = [starts[i] for i in range(len(words))]
    gaps = pauses(a)
    for s, e in gaps:
        # Only the last word before the voice comes back can belong after it.
        i = max((i for i, x in enumerate(st) if x < e), default=None)
        if i is not None and st[i] >= s - 20:
            st[i] = e
    off = max((min(abs(e - x) for x in st) for _, e in gaps), default=0)
    steps = np.diff(st + [last])
    why = None
    if (steps <= 0).any():
        why = 'order'
    elif steps.max() > 300:
        why = 'a word over 3 s'
    elif off > 25:
        why = f'pause {off / 100} s from any word'
    return st + [last], why


if '--test' in sys.argv:
    n = int(sys.argv[sys.argv.index('--test') + 1])
    have = [v for v in sorted(bn) if os.path.exists(path_of(v))]
    diffs, failed = [], []
    for vid in random.Random(1).sample(have, min(n, len(have))):
        t, why = time_verse(vid)
        if why:
            failed.append(f'{vid} ({why})')
        if t:
            diffs += np.abs(np.array(t) - np.array(bn[vid][1:])).tolist()
    print(f'test: {len(diffs)} words, median {np.median(diffs) / 100:.2f} s apart, '
          f'90% within {np.percentile(diffs, 90) / 100:.2f} s; not passed: {failed or "none"}')

for vid in [v for v in plain if v not in bn]:
    t, why = time_verse(vid)
    print(vid, why or 'timed')
    if not why:
        bn[vid] = [os.path.getsize(path_of(vid))] + t
with open(ASSET, 'w') as f:
    json.dump(times, f, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
left = [v for v in plain if v not in bn]
print('still without times:', ', '.join(left) or 'none')
sys.exit(1 if left else 0)
