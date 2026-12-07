# Verse data format (what the app reads)

The app reads one bundled JSON file at start-up, entirely offline:

1. `assets/data/gita.json` if it exists (the real dataset, copied from
   `data/gita.json`, which the dataset work produces; its own notes are in
   `data/README.md`).
2. Otherwise `assets/data/verses.sample.json`, a small placeholder sample of
   nine verses (2.22, 2.47, 2.54 to 2.58, 2.70, 6.19). The app then shows a
   "Test build" notice on the home screen and in Settings.

The parser is `lib/data/models.dart` and `lib/data/verse_library.dart`. The
format was agreed with the dataset work on 7 Dec 2026.

## Top level

```json
{
  "schema_version": 1,
  "sources": [{"id": "sanskrit", "title": "...", "licence": "Public domain"}],
  "chapters": [ ... ],
  "verses": [ ... ]
}
```

- `schema_version` must be `1`. Any other value stops the file loading (so a
  future format change can't be misread silently).
- `sources` is shown in Settings under "Sources and licences". Every text in
  the app needs an entry here (see CLAUDE.md, content rules). An optional
  `credit` gives the short credit line, e.g. `"Annie Besant, 1922"`; without
  it the app uses the title up to its first comma.
- `meta` (optional, ignored by the app) is free-form notes.

## Chapter

```json
{"number": 2, "name_sa": "साङ्ख्ययोग", "name_iast": "Sāṅkhya Yoga",
 "name": {"en": "The Way of Understanding", "hi": "...", "bn": "..."},
 "verse_count": 72}
```

`verse_count` is the standard count (700 in total; chapter 13 has 34).
The chapter wheel treats a chapter as finished once all its bundled verses
are read and there are at least `verse_count` of them.

## Verse

```json
{
  "id": "2.58", "chapter": 2, "verse": 58,
  "speaker": "krishna", "speaker_line": null,
  "devanagari": "line one ।\nline two ॥",
  "bengali": "...", "iast": "...",
  "words": [{"sa": "yadā", "meaning": {"en": "when", "hi": "...", "bn": "..."}}],
  "translations": {
    "en": {"faithful": "...", "plain": "...", "everyday": "..."},
    "hi": {"plain": "..."},
    "bn": {"plain": "..."}
  },
  "passage": {"start": "2.54", "end": "2.72"},
  "picture": {"motif": "tortoise"},
  "sources": ["sanskrit", "shashwat-draft"]
}
```

| Field | Required | Notes |
|---|---|---|
| `id` | yes | `"chapter.verse"`. Verses printed together use `"1.4-6"` with `verse_end`. |
| `chapter`, `verse` | yes | Integers. Sort order is chapter, then verse. |
| `verse_end` | no | Last verse of a merged range. |
| `extra` | no | `true` for verses outside the standard 700 (e.g. `13.0`). Readable in the chapter list, never picked as today's verse. |
| `kind` | no | `teaching`, `question` or `narration`. |
| `wisdom` | no | `true` for verses on the Wisdom reading path. When any verse has it, today's verse is drawn only from those. |
| `group` | no | `{"start": "1.4", "end": "1.6"}` for verses read together as one card, else `null`. Today and Simple mode show the whole group ("1.4 to 1.6", texts joined in order) and never start mid-group; the verse screen still pages verse by verse with a "Read together" note. |
| `speaker` | no | `dhritarashtra`, `sanjaya`, `arjuna` or `krishna`. |
| `speaker_line` | no | The printed "X उवाच" heading, only where the book prints one. When present, the verse screen shows "Arjuna said" (in the UI language) above the verse. |
| `devanagari`, `bengali`, `iast` | no | Lines joined by `\n`, no verse number at the end. Bengali readers see `bengali`; others see `devanagari`. `iast` is the Sanskrit translation mode. Use standard IAST (`ṃ`, not `ṁ`); the bundled fonts cover it. |
| `words` | no | Word-by-word meanings, keyed by language. Empty list is fine. |
| `translations` | no | Language (`en`, `hi`, `bn`) to mode (`faithful`, `plain`, `everyday`, `classic`). `classic` is a public-domain translation (Annie Besant, 1922, for English). `null` or missing values count as "not ready". |
| `translation_sources` | no | Same shape as `translations`, values are source ids, e.g. `{"en": {"faithful": "en-besant"}}`. A translation with a source gets a credit line under it: "Translation: Annie Besant, 1922". |
| `passage` | no | The reading this verse belongs to, for "Continue the reading". `null` hides the link. |
| `picture.motif` | no | Placeholder art key until real picture cards exist (`tortoise`, `lamp`, `ocean`; anything else draws a neutral symbol). |
| `sources` | no | Source ids (strings). Objects with a `source` key are also accepted. |

## What the app shows when something is missing

- Translation in the chosen language missing: English is shown, with a note
  "Not ready in your language yet".
- The chosen mode missing: the nearest mode is shown (Everyday, then Plain,
  then Faithful, then the 1922 classic), with a note and its credit line.
- No translation at all: "The translation of this verse is being prepared",
  and the Sanskrit stays on screen. Simple mode shows the same line.
- No word meanings: the Word mode says they are being prepared.
- Today's verse (placeholder rule until reading paths exist): one Wisdom-path
  verse a day in reading order, counted from the day the app was first opened.
