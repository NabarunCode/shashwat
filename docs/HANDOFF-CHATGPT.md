# Shashwat: handoff brief for a second AI assistant

Written 7 Dec 2026, last updated 9 Dec 2026. Paste this whole file into a new
chat. You (the assistant reading this) will work on the app alongside another AI assistant (Claude).
Both of you commit to the same private GitHub repo, so follow the working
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
  all 18 chapters. A "Buy me a coffee" link only on the website, GitHub and
  the F-Droid build, never in the Play build.
- The F-Droid build must contain no Google or Firebase libraries.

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

## 4. Locked decisions (7 and 8 Dec 2026; log in docs/DECISIONS.md)
- D1 Name: Shashwat, store title "Shashwat: Bhagavad Gita Daily".
- D2 Framework: Flutter.
- D3 Launch languages: English, Hindi, Bengali (Kolkata-style Bengali).
- D4 Manusmriti: not in v1.
- D5 Translations: own work and public domain only. Never use, and never
  ask permission for, modern copyrighted translations or commentaries.
  New English is written fresh from the Sanskrit, reading other
  translations only for understanding, never copying.
- D6 Google Play developer account created (personal account, developer
  name "Shashwat App", EU non-trader, no website yet).
- D7 Source of truth: the private repo NabarunCode/shashwat.
- D8 English style: our own Faithful and Plain English (written from the
  Sanskrit, draft until the scholar reviews it); Annie Besant 1922
  (public domain) kept unchanged as a credited "1922 translation" and
  fallback.
- D9 Two reading paths: Full (every verse, default) and Wisdom (655
  verses: Krishna's teaching, Arjuna's questions, a few key narrated
  verses; skips battle scenes and warrior lists).
- D10 Reading groups: verses that only make sense together are shown as
  one card; standard verse numbers are kept.
- D11 App id: `in.shashwat.gita` (permanent once uploaded to Play).
- D12 App created in Play Console (free, default language English UK);
  Play developer account verified and active.
- D13 Play builds: signed `.aab` from GitHub Actions (`build-aab.yml`, run
  by hand), upload key only in repo secrets, never in the repo. Version
  code = workflow run number.
- D14 Play setup done: no ads, no sign-in, audience 13+, no data
  collected, Books & reference, privacy policy, brass diya icon, AI-made
  assets declared.
- D15 Closed test live on Play since 8 Dec 2026 (all 178 countries). Not
  public yet: needs 12+ testers opted in for 14 days.
- D17 Fixes from the first phone test: steady two-line verse heading,
  pada line breaks, "Listen · coming soon", fallback note, diya icon.
- D18 Meaning-first layout: translation first, Sanskrit collapsed to one
  line with "Show full verse" (remembered; Settings switch), never hidden.
- D16 Emulator tests on GitHub Actions. D19 In-app update banner. D20
  Every app change on main is uploaded to the closed test automatically.
  D21 Second phone test (resume, swipe, text size, favourites). D22 Hindi
  and Bengali Plain meanings, drafts for scholar review. D23 UX panel
  changes (bottom bar Today / Read / Feelings, Tele-MANAS helpline).
  D24 Play Integrity and device checks left off. D25 round header buttons
  in both views (no captions) and a page-like swipe that follows the finger. Design decisions are
  logged too; read docs/DECISIONS.md for the details.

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
- `design/`: home screen mockups (Full and Simple mode, HTML).
- `data/gita.json` (700 verses + 13.0), `data/arnold.json`,
  `data/SOURCES.md`, `data/raw/`, `data/translations/`;
  `tools/dataset/` builds and checks the dataset (merged in PR #1).
- `lib/` the Flutter app (merged in PR #2 and #3): screens welcome,
  full_home, simple_home, verse, read, settings; widgets chapter_wheel,
  picture_card, weekly_rhythm, mode_switch, language_picker; `l10n/` ARB
  files for en, hi, bn. Also `assets/fonts`, `android/`, `test/`.
  Package `in.shashwat.gita` (D11). The app bundles `data/gita.json`.

Live: closed test on Play (D15). Every app change merged to main is built,
signed and uploaded to the closed test (D20). Open items: real picture
cards. Round header icons and the fluid swipe are in D25.
See `docs/STATUS.md` for the current picture.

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
      "hi": { "faithful": null, "plain": null, "everyday": null },
      "bn": { "faithful": null, "plain": null, "everyday": null }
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
- Fonts: Gotu, Hind, Hind Siliguri bundled (OFL). Never use the
  `google_fonts` package (it downloads at runtime). Use ṃ, not ṁ.

## 8. Open work (good places to help)
- Word meanings (`words`) for all verses: must be original or public domain.
- Everyday English, then Hindi and Bengali (Faithful and Plain English are
  drafted in PR #1). Any Sanskrit wording question goes to the scholar reviewer.
- Verse screen detail: translation mode switch and card flip.
- Picture card prompts for the 108 launch verses (owner generates them).
- Audio pipeline: audio and pictures on Cloudflare R2, downloaded per chapter.
- Reminder (inexact alarm with back-off) and weekly rhythm logic.
- F-Droid build flavour without Google libraries.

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
