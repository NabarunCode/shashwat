# Bengali meanings in Nabarun's voice (D108)
Run as a Hugging Face GPU job (A100, about 3 hours in all for 701 verses,
about $6). Each verse is tried until every check passes.

- `full.py`: makes, checks, repairs and times the files. Settings are at the
  top of the file. It carries on from an earlier run with the same `OUT`.
- `check.py`: the faults it looks for. `lex.py` and `g2p.py`: how each word
  should sound (Kolkata).
- `spell.py`: spellings given to the voice only. The app's text never changes.
- `oggcut.py`: cuts silence from the start of an Opus file without encoding again.
- `../loudness.py` is needed beside `full.py`.

Two inputs are not in this public repository: `r35.wav`, Nabarun's voice
clip, and `texts.json`, which is `{verse id: Bengali Plain text}` from
`data/gita.json`. Then: `../word_times/add_takes.py`.
