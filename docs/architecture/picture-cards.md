# Picture cards and chapter murals

Every verse shows a picture: one of 108 hand-picked **cards** for the
best-known verses, or one of 90 **chapter murals** for the rest. Decision:
D26. Style pack, prompts and hand-check list: `design/picture-cards/`.

## The flow

```
design/picture-cards/cards.json    108 verses: subject, framing (1 of 10),
design/picture-cards/murals.json   lead ink (1 of 5), people flag; murals:
            │                      18 chapters x 5 speaker variations
            ▼
prompt = subject + framing + lead ink + people rule (if any) + locked style
            │
            ▼
tools/cards/hf_batch.py, hf_murals.py   Qwen-Image on a Hugging Face GPU,
            │                           4 tries per verse, fixed seeds
            ▼
private Hugging Face dataset ── gallery ── hand check, best try picked
            │
            ▼
assets/cards/<chapter>.<verse>.webp  (108, about 5 MB)
assets/murals/                        (90, 1024 x 512, about 5.4 MB)
            │
            ▼
app: card if the verse has one, else the chapter mural for its speaker,
rotated so neighbouring verses never share a picture; always 2:1
```

## The look (locked 9 Dec 2026)

Muted risograph halftone: three faded inks (dusty teal, muted saffron, soft
ochre) on warm off-white paper, one clear subject in a wide middle band so
the picture survives cropping. Nabarun chose it over gouache after seeing
both inside the real app screens. Only subject, framing and lead ink change
per card; the style text is identical every time.

## Content rules

- The Gita's own images first: 2.22 clothes, 2.58 tortoise, 2.70 ocean,
  3.38 smoke and mirror, 5.10 lotus leaf, 6.19 lamp, 15.1 inverted tree, and
  others the Gita names (7.7 pearls on a string, 11.29 moths and flame).
- Krishna only as a symbol: flute, peacock feather, chariot, conch or a
  silhouette, never a face. People only as silhouettes or from behind.
- Murals show who speaks: Krishna as flute and peacock feather, Arjuna as
  the Gandiva bow or Devadatta conch, Sanjaya as chariot or lamp,
  Dhritarashtra as the palace.
- Every card is checked by hand and rejected for letters or a signature, any
  face, broken hands or legs, an unclear subject at phone size, looking like
  another accepted card, style drift, or anything disrespectful to a
  tradition (full list in `design/picture-cards/README.md`).

## Model and licence

The cards were planned for FLUX.1 [schnell] on the home GPU, and
`tools/cards/queue_cards.py` still drives that. In practice they are
rendered with **Qwen-Image (Apache 2.0)** on Hugging Face, because the home
RTX 4070's 12 GB is too small for it (D26, 9 Dec). Both licences allow
commercial use. FLUX.1 [dev] and downloaded LoRAs trained on it are never
used (non-commercial licence). CLAUDE.md's product rules still say "FLUX.1
[schnell] only" and should be updated to match D26.

## Why it is built this way

- **Distinct pictures help memory** only when neighbours look different, so
  framing and lead ink are spread across verses.
- **Bundled, not downloaded.** About 10 MB of WebP keeps every picture
  offline from the first launch.
- **Cost.** About US$2 for 108 cards x 4 tries on Hugging Face, reported
  before each batch runs.
