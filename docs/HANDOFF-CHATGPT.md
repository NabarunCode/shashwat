# Shashwat: handoff brief for a second AI assistant

Written 7 Dec 2026, last updated 17 Dec 2026. Paste this whole file into a new
chat. You (the assistant reading this) will work on the app alongside another AI assistant (Claude).
Both of you commit to the same GitHub repo (public since 11 Dec 2026), so follow the working
rules at the end exactly.

## 1. What we are building
Shashwat: Bhagavad Gita Daily. A free Bhagavad Gita app for Android, built
in Flutter (iPhone later from the same code). The owner is a solo developer
in Kolkata, India.

## 2. The promise (never break)
- Free forever: no paywall, trial, subscription, ads or locked feature.
- No account. Works offline. No tracking, no analytics SDKs.
- Optional tips only after launch, never in the first release: Google Play
  Billing, one-time consumable ₹100 / ₹500 / ₹1,000, unlock nothing, called
  "tips" (not donations). Shown only in Settings and once after finishing
  all 18 chapters. A "Buy me a coffee" link only on the website and GitHub,
  never in the app.
- Google Play only. There is no F-Droid build (D66).

## 3. Product rules
- All ages. Two modes chosen at first launch, changeable in Settings:
  Simple (big text 19 to 24 px, one language, Listen, Previous, Next, nothing
  else) and Full (features revealed gradually: weekly rhythm after day 3,
  picture cards after week 1).
- Read-only: users read and listen. No recording, no typing.
- Today = one verse (about 1 min of audio) plus "Continue the reading" for
  the full passage (3 to 7 min).
- Translation mode per verse: Sanskrit / Word / Faithful / Plain / Everyday.
- Sanskrit shown in Devanagari, Bengali script and roman (IAST).
- Picture card per verse (108 best-known verses at launch): the Gita's own
  images first (2.22 clothes, 2.58 tortoise, 2.70 ocean, 6.19 lamp, 15.1
  inverted tree), each card visually distinct, Krishna only symbolically
  (flute, chariot, feather, silhouette), never a generated face. Made with
  Qwen-Image on Hugging Face (Apache 2.0; D26) or FLUX.1 [schnell], never
  FLUX.1 [dev], checked by hand.
- Gamification: weekly rhythm (5 of 7 days keeps the week), 18-spoke chapter
  wheel, card collection, recall game. Never: streaks that reset to 0,
  leaderboards, paid streak repair, guilt wording.
- One reminder a day at the user's time, inexact alarm (no exact-alarm
  permission), backs off after 3 ignored days, stops after 7.
- No AI chat in the MVP.

## 4. Locked decisions (D1 to D67; details in docs/DECISIONS.md)
Read docs/DECISIONS.md itself before changing anything: an entry that was
later replaced carries a "Now:" line saying what replaced it. In short:
- Basics: name Shashwat (D1), Flutter (D2), English, Hindi, Bengali (D3), no
  Manusmriti in v1 (D4), own and public-domain translations only (D5), Play
  account (D6), this repo is the source of truth and public since 11 Dec
  (D7, D67), app id `in.shashwat.gita` (D11), Google Play only (D66).
- Content: our own Faithful and Plain English, Besant 1922 as "1922" (D8);
  Full and Wisdom reading paths, Wisdom the default for new installs (D9,
  D45); reading groups (D10); Hindi and Bengali Plain by Claude, scholar
  review pending (D22); Hindi and Bengali chips show Sanskrit and Plain only
  (D51).
- Play: created (D12), signed .aab built by hand on main (D13, D37),
  declarations (D14), closed test from 8 Dec (D15), public on Play since 24 Dec (code 45), update
  banner (D19), release notes in docs/CHANGELOG.md for every app PR (D32),
  automatic version names (D28).
- Screens: meaning first, Sanskrit folded but never hidden (D18); round
  56 dp header buttons, no captions, swipe that follows the finger (D25);
  two views only (D44); one verse screen with Simple's frame (D46, D56);
  Full view's Today tab is Verse of the day from a hand-picked list (D48)
  with controls pinned like Simple (D55); Full's bar on every reading
  screen (D52); swipes chain (D54); full-bleed pictures (D63); translation
  switch under the meaning (D64); one Chapters title (D65); Settings order
  (D62); tips and pinch (D41); swipe hint (D30).
- Features: Feelings list with Tele-MANAS (D23); daily reminder (D59); share
  a verse as a picture (D60); chapter wheel spoke draws itself (D61).
- Pictures: halftone cards and chapter murals, Qwen-Image on Hugging Face,
  never FLUX.1 [dev] (D26).
- Audio (Listen): voices (D31, D39, D40), all 700 verses rendered (D33),
  loudness gate -16 LUFS (D38), private R2 behind a free Worker, never
  billed (D36, D42), tanpura background (D43), progress line and playing on
  after leaving the app (D47).
- Guards: UI guard with design lock and goldens (D27), docs freshness check
  (D49), quality standard (D50), screen-map test (D52), emulator robot
  (D53, by hand), review checks (D57), fewer Actions minutes (D37).

Pending, not locked: how test builds run on the owner's PC (cloud containers
cannot download the Android SDK; GitHub Actions builds the APKs and the AAB).

## 5. Content and licensing rules (the biggest risk)
- Every text needs a source and licence note (see data/SOURCES.md).
- Indian copyright: author's life + 60 years. Public domain only.
- Never bundle BBT (Prabhupada), JKYog, Chinmaya, Gita Press or any other
  modern commentary or translation. Not even "for reference" in the repo.
- Excluded on purpose: Sivananda (copyright status unconfirmed), the
  word-meanings in the `gita/gita` GitHub dataset (derived from JKYog).
- Present traditions neutrally; label any commentary by its tradition.
- No em dashes in app copy.

## 6. Repo layout and status
Current progress is in `docs/STATUS.md`: read it first. On `main`:
- `CLAUDE.md`: the rules (read first; they apply to you too).
- `README.md`, `docs/DECISIONS.md` (decisions log), `docs/STATUS.md`,
  `docs/HANDOFF.md` (full research), `docs/plan.html`, this file.
- `docs/verse-data-format.md`: the data format the app reads.
- `docs/DESIGN.md`: the UI spec for every screen (D34); `docs/architecture/`:
  one note per flow.
- `design/`: the first home screen mockups from the 7 Dec plan (historical).
- `data/gita.json` (700 verses + 13.0), `data/arnold.json`,
  `data/SOURCES.md`, `data/raw/`, `data/translations/`;
  `tools/dataset/` builds and checks the dataset (merged in PR #1).
- `lib/` the Flutter app: `screens/` (welcome, simple_home, full_home,
  read, verse, feelings, settings, about_texts), `widgets/`, `audio/`
  (Listen), `reminder/`, `share/`, `state/`, `data/`, `l10n/` (en, hi, bn).
  Also `assets/` (fonts, pictures), `android/`, `test/` (goldens, design
  lock, parity and screen-map tests).
  Package `in.shashwat.gita` (D11). The app bundles `data/gita.json`.

Live: public on Google Play since 24 Dec 2026 (code 45). Play bundles are built by hand on main
when an upload is wanted (D37). See `docs/STATUS.md` for the current picture.

## 7. Data schema (data/gita.json, schema_version 1)
```
{
  "schema_version": 1,
  "sources":  [ { "id", "title", "licence", ... } ],
  "chapters": [ { "number", "name_sa", "name_iast", "name_bengali",
                  "name": { "en", "hi", "bn" }, "verse_count",
                  "wisdom_count" } ],
  "verses": [ {
    "id": "2.47", "chapter": 2, "verse": 47, "extra": false,
    "speaker": "krishna", "speaker_line": "श्रीभगवानुवाच",
    "kind": "teaching",                   // e.g. narration, teaching
    "wisdom": true,                       // on the Wisdom path (D9)
    "group": { "start": "2.47", "end": "2.47" },  // reading card (D10), or null
    "devanagari": "...", "bengali": "...", "iast": "...",
    "words": [],                          // word meanings: still empty
    "translations": {
      "en": { "faithful": "our own", "plain": "our own",
              "everyday": null, "classic": "Besant 1922" },
      "hi": { "faithful": null, "plain": "our own", "everyday": null },
      "bn": { "faithful": null, "plain": "our own", "everyday": null }
    },
    "translation_sources": { "en": { "faithful": "en-shashwat",
                             "plain": "en-shashwat", "classic": "en-besant" } },
    "passage": ..., "sources": ...
  } ]
}
```
- Numbering: standard 700 verses. Chapter 13 has 34; Arjuna's extra opening
  question is kept as id "13.0" with "extra": true.
- Sanskrit from Gita Supersite (IIT Kanpur). Bengali script and IAST are
  generated by script (khanda-ta; য় between vowels, to be confirmed by a
  Bengali reader).
- Every translation field must name its source id in `translation_sources`.
- Fonts: Gotu, Hind, Hind Siliguri bundled (OFL; Hind Siliguri has Noto Sans
  Bengali digits, D70). Never use the
  `google_fonts` package (it downloads at runtime). Use ṃ, not ṁ.

## 8. Open work (good places to help)
- Word meanings (`words`) for all verses: must be original or public domain.
- Everyday English, then Faithful and Everyday in Hindi and Bengali. Any
  Sanskrit wording question goes to the scholar reviewer.
- Picture-card collection and recall game (planned, not designed yet).
- Done already, do not redo: Listen audio (D42), daily reminder (D59),
  share picture (D60), weekly rhythm and chapter wheel.

## 8b. Quality standard (D50)
Read the "Quality standard" section of CLAUDE.md before any UI or audio
work. The owner expects it right on the first pass: judge by screenshots
and real interaction, motion with meaning (slide, not fade) with a
reduced-motion fallback, Simple and Full alike, failure and edge paths
tested, full screen without clutter, contrast checked in light and dark,
no em dashes, and anything measurable checked in the pipeline.

## 9. Working rules for two AIs on one repo
1. Never commit to `main` directly with code. Make a branch named
   `chatgpt/<short-topic>` from the latest `main`, and open a pull request.
   Claude uses `claude/...` branches. Doc-only decision updates may go to
   `main`.
2. Before starting, pull `main` and check open PRs so you do not redo or
   overwrite work in progress. Do not push to someone else's branch.
3. Keep each PR small and about one thing. Say in the description which
   files it touches.
4. When the owner locks a decision, add a dated entry to `docs/DECISIONS.md`
   (next number after the last one) and update the Decisions section of
   `CLAUDE.md`. Never edit an old entry; add a new one that replaces it.
5. Every new text or asset gets a source and licence line in
   `data/SOURCES.md`.
6. Verify facts (Play policy, prices, licences, dates) with a live search
   before stating them, and say what could not be verified.
7. Never commit secrets: keystores, `.env`, API keys, signing configs.
8. Ask the owner before any large code generation or build.
9. UI guard (D27): every UI change is checked against `docs/DECISIONS.md`
   and the approved sizes in `test/design_lock_test.dart`. Never shrink or
   change an approved element as a side effect. Run
   `flutter test test/design_lock_test.dart` and `flutter test --tags golden`
   before pushing. Update goldens (`--update-goldens`) only for intended
   changes and list the changed screens in the PR. The CI posts before/after
   pictures; the owner approves a visual change by saying OK in chat (no
   label). Never merge with the UI guard red.
10. Versions (D28): never reuse a version name. The Play build picks the
   patch number itself; raise MINOR in `pubspec.yaml` only for a feature
   release. PR titles become the testers' "What's new", so write them in
   plain words.
