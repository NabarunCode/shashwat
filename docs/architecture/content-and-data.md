# Content and data

Every word the app shows, where it comes from, and who checks it. The
licence rules are in CLAUDE.md: Sanskrit, our own translation, and public
domain only. Full source table: [`data/SOURCES.md`](../../data/SOURCES.md).
File format: [`data/README.md`](../../data/README.md).

## The flow

```
data/raw/  (unchanged snapshots of the sources)
   ├─ Sanskrit, Gita Supersite (IIT Kanpur)          public domain
   ├─ Annie Besant, 1922 English                      public domain
   └─ Edwin Arnold, 1885 English verse                public domain
data/translations/  (our own text, CC0)
   └─ en_ / hi_ / bn_shashwat.json   Faithful and Plain meanings
            │
            ▼
tools/dataset/build_dataset.py  ── adds Bengali script and roman letters,
            │                      typo fixes, Wisdom path, reading groups,
            │                      passages, picture motifs
            ▼
data/gita.json  (701 entries: 700 verses + Arjuna's extra question 13.0)
            │
            ├─ tools/dataset/check_dataset.py  cross-checks the Sanskrit
            │                                  letter by letter, and Besant's
            │                                  English against its Sanskrit
            ▼
bundled in the app, read once at start-up
```

Nobody edits `gita.json` by hand. Every change goes through the build
script, so it is recorded and repeatable.

## What is in it today (checked 17 Dec 2026)

| Text | English | Hindi | Bengali |
|---|---|---|---|
| Sanskrit, three scripts (Devanagari, Bengali, roman) | all 701 | all 701 | all 701 |
| Faithful (our own) | 701 | not yet | not yet |
| Plain (our own) | 701 | 701 | 701 |
| Everyday | dropped (D117) | dropped | dropped |
| 1922 translation (Besant) | 701 | none | none |
| Word meanings | dropped (D117) | dropped | dropped |

Also per verse: speaker, kind (teaching, question, narration), Wisdom path
flag (655 verses, D9), reading group (43 groups, D10), passage for "Continue
the reading", and the source id of every translation field.

## Review status

All our own translations are **drafts** until reviewed, and the app says so
in its credit line. The Sanskrit scholar reviews English, Hindi and Bengali
chapter by chapter (D8, D22). Two Sanskrit readings wait for the scholar:
14.23 and 18.68. The Bengali reader confirms the য় spelling rule.

## Why it is done this way

- **No permissions to chase.** Modern translations (BBT, Gita Press,
  Chinmaya, JKYog and others) are copyrighted. Writing our own from the
  Sanskrit, plus texts long out of copyright, means nobody's permission is
  ever needed (D5). Other translations may be read to understand a verse,
  never copied or reworded.
- **Besant stays visible.** Her 1922 text is shown as a credited option, so
  readers have a published translation alongside ours (D8).
- **Excluded on purpose:** Sivananda (copyright status abroad unconfirmed),
  the word meanings in the `gita/gita` dataset (derived from a copyrighted
  edition). Details in `data/SOURCES.md`.
- **Standard numbering.** The 700-verse count used by Gita Press and
  Shankara, so verse numbers match what readers know; 13.0 is kept but not
  counted.
