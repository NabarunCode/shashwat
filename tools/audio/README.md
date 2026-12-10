# Listen-mode audio tools

Renders run as Hugging Face Jobs; outputs go to the private dataset
`hinabarun/shashwat-audio-samples` under `v1/{sa,en,hi,bn}/CC/ID.opus` (D31, D33).

| File | What it does |
|---|---|
| `loudness.py` | Loudness normaliser and **gate** (D38). Every file must be -16 LUFS ±1 with true peak at or below -1.5 dBTP, and at least 1 s long. |
| `common.py` | Shared job helpers. `opus()` normalises every file on encode; `push()` runs the gate on the whole batch and refuses to upload if any file fails. |
| `chant.py` | Sanskrit chant, Vagdhenu. Run from a vagdhenu checkout. |
| `parler_sa.py` | Spoken Sanskrit, Indic Parler voice Aryan (default Listen voice, D39), with a length check per verse. |
| `parler.py` | Meanings, Indic Parler-TTS (`en` Mary, `hi` Divya, seed 7). |

## The gate (D38, never skip)
No audio file or sample goes to Nabarun, the app or R2 until it passes:

```
python tools/audio/loudness.py check <folder>          # exit 1 on any miss
python tools/audio/loudness.py fix <in> <out>          # normalise, then gate
```

Hand-off messages quote the gate line (files, loudness range, highest peak).
Why: on 10 Dec 2026 the first full render went out with Hindi about 18 dB
quieter than English and Sanskrit, and English peaking at 0 dBTP. Only file
counts had been checked. Nabarun found it by ear.

How the normaliser works: gain to -16 LUFS, a peak limiter, Opus encode, then
re-measure and correct the gain. It tries the gentlest limiter ceiling first
(-2 dBFS) and steps down to -6 dBFS only when Opus pushes the peak over the
gate (Opus at 32 kbps adds up to about 2 dB of peak overshoot).
