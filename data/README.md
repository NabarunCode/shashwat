# Verse data

The app's offline text. Built by `tools/dataset/build_dataset.py` from the raw
sources in `data/raw/`; checked by `tools/dataset/check_dataset.py`. Do not edit
`gita.json` by hand: change the build script and rebuild, so every change is
recorded.

```
pip install "indic_transliteration==2.3.*"
python3 tools/dataset/build_dataset.py
python3 tools/dataset/check_dataset.py        # add --no-network to skip the cross-check
```

| File | What it holds |
|---|---|
| `gita.json` | All 700 verses plus chapter list. The app reads this. |
| `arnold.json` | Edwin Arnold's English verse rendering, one entry per chapter. |
| `raw/` | Unchanged source snapshots the build reads. |
| `SOURCES.md` | Source and licence of every text. |

## gita.json (schema_version 1)

```jsonc
{
  "schema_version": 1,
  "sources": [{ "id": "en-besant", "credit": "Annie Besant, 1922", "title": "...", "licence": "..." }],  // "credit" (short, for the UI) only on translations
  "chapters": [{
    "number": 2,
    "name_sa": "साङ्ख्ययोग",          // Devanagari
    "name_iast": "sāṅkhyayoga",
    "name_bengali": "সাঙ্খ্যযোগ",      // Sanskrit name in Bengali script
    "name": { "en": "The Path of Knowledge", "hi": null, "bn": null },
    "verse_count": 72,                 // standard count, excludes "extra" verses
    "wisdom_count": 69                 // verses on the Wisdom path
  }],
  "verses": [{
    "id": "2.47",                      // "chapter.verse", stable key
    "chapter": 2,
    "verse": 47,
    "extra": false,                    // true only for 13.0, see below
    "speaker": "krishna",              // dhritarashtra | sanjaya | arjuna | krishna
    "speaker_line": null,              // "श्रीभगवानुवाच" etc. only where the book prints it
    "kind": "teaching",                // teaching (Krishna) | question (Arjuna) | narration
    "wisdom": true,                    // on the Wisdom path (D9)
    "group": { "start": "1.4", "end": "1.6" },  // or null: read with neighbours (D10)
    "devanagari": "line 1।\nline 2॥", // half-verses joined by \n, no verse number
    "bengali": "...",                  // same Sanskrit in Bengali script
    "iast": "...",                     // roman letters, no dandas
    "words": [],                       // later: [{ "sa": "karmaṇi", "meaning": { "en": "...", "hi": "...", "bn": "..." } }]
    "translations": {
      "en": { "faithful": "You have a right to the work alone...", "plain": "Do your work...",
              "everyday": null, "classic": "Thy business is with the action only..." },
      "hi": { "faithful": null, "plain": null, "everyday": null },
      "bn": { "faithful": null, "plain": null, "everyday": null }
    },
    "translation_sources": { "en": { "faithful": "en-shashwat", "plain": "en-shashwat", "classic": "en-besant" } },
    "passage": null,                   // later: { "start": "2.54", "end": "2.72" }
    "sources": ["sa-gitasupersite"]    // ids into the top-level "sources" list
  }]
}
```

Rules the app can rely on:

- Numbering is the standard 700-verse count used by Gita Press and Shankara.
  Chapter 13 has 34 verses and starts with "idaṃ śarīraṃ".
- Some editions open chapter 13 with an extra question from Arjuna ("prakṛtiṃ
  puruṣaṃ caiva..."). It is included as id `13.0`, `verse: 0`, `extra: true`, and
  is not counted in `verse_count`. Verses are in reading order, so 13.0 comes
  before 13.1.
- Every translation and word-meaning field may be `null` or empty.
- English modes: `faithful` and `plain` are Shashwat's own translation, written
  from the Sanskrit (draft until the scholar reviews it; source file
  `translations/en_shashwat.json`). `classic` is Annie Besant's 1922
  translation, filled for all 701 entries, shown as a credited "1922
  translation" option and used as the fallback while our own text is being
  written. `everyday` is not started. Show the credit from `translation_sources`
  via each source's short `credit`.
- Besant's archaic spelling (thee, spake, Pârtha) is kept as printed. Her
  footnotes are left out.
- Two reading paths (D9): the full text reads every verse in order; the
  Wisdom path reads only verses with `wisdom: true` (655 of 700), skipping
  battle scenes, lists of warriors and Arjuna's family-and-caste argument
  (1.33 to 1.44) but keeping his crisis. Rules are in `build_dataset.py`.
- Reading groups (D10): verses that form one sentence or moment share a
  `group`. Show a group as one card labelled "1.4 to 1.6", with each verse's
  text in order (the Plain English is written to flow when joined). Never start
  Today, a share card or audio in the middle of a group. Verse numbers never
  change. A group is never split by the Wisdom path. Chapters 1 to 6 are
  grouped; 7 to 18 get groups when their English is written.
- New fields may be added; existing fields keep their meaning within a
  `schema_version`.

## arnold.json

```jsonc
{
  "schema_version": 1, "source": "en-arnold", "title": "The Song Celestial", ...
  "chapters": [{
    "chapter": 1,
    "text": "Dhritirashtra:\nRanged thus for battle on the sacred plain--\n...",
    "colophon": "HERE ENDETH CHAPTER I. ...",
    "footnotes": [{ "n": 1, "text": "Some repetitionary lines are here omitted." }]
  }]
}
```

Arnold wrote a verse rendering without verse numbers and left out some verses,
so his text is offered per chapter (for example as "Read the 1885 English
poem"), never matched to single verses. `[FN#n]` marks in the text point to the
chapter's `footnotes`.
