# Bengali meanings in Nabarun's voice (D108)
Run as a Hugging Face GPU job (A100; see D108 for the cost). Each verse is tried until every check passes.

- `full.py`: makes, checks, repairs and times the files. Settings are at the
  top of the file. It carries on from an earlier run with the same `OUT`.
- `check.py`: the faults it looks for. `lex.py` and `g2p.py`: how each word
  should sound (Kolkata).
- `vowels.json`: the first vowel of each word by its place in the verse, because
  the same letters can be said two ways: AE (দেখে, sees), E (দেখে, having seen),
  OO (করে, does), O (করে, having done). Nabarun's rules, 25 Dec 2026.
- `spell.py`: spellings given to the voice only. The app's text never changes.
- `length.py`: run it after `full.py`. It lists first vowels held too long and
  shortens them without recording again.
- `oggcut.py`: cuts silence from the start of an Opus file without encoding again.
- `../loudness.py` is needed beside `full.py`.

Two inputs are not in this public repository: `r35.wav`, Nabarun's voice
clip, and `texts.json`, which is `{verse id: Bengali Plain text}` from
`data/gita.json`. Then: `../word_times/add_takes.py`.
