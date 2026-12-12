# Status: where things stand

Updated 12 Dec 2026 (IST). Update this file whenever work lands or starts.
Locked decisions live in `docs/DECISIONS.md`; this file is progress only.
Rule: write only what was checked. Anything not checked says "not verified".
Kept current by checks, not memory (D49): a PR that changes `lib/` fails
unless it updates this file, and every Play bundle build writes its code
and version into the "Latest build" line below.

## Where we are (11 Dec 2026)
The app is in a **closed test on Google Play**, not public yet. Opt-in link:
https://play.google.com/apps/testing/in.shashwat.gita

<!-- build:latest -->
- **Latest build: code 30** (1.1.26, 12 Dec 2026). Built and not uploaded yet (upload the .aab by hand); testers get it after Google's review.
<!-- /build:latest -->
- **In progress: reviews that catch what Nabarun catches (D57)**: a test
  that diffs every visible element of Simple and Full, a check that every
  control earns its place, and a replay of both on the commits before his
  past finds (`tools/review/replay_finds.sh`). Test-only, no visual change.
- **In progress: Settings ordered by need (D62)**: Language, reminder,
  theme, Listen group, then view and path; a test checks every row with
  audio on.
- **Merged, next build: chapter wheel spoke draws itself (D61)** when a chapter
  is finished.
- **Merged, next build: share a verse as a picture (D60)**, from the share icon
  beside the star on every verse heading.
- **Merged, next build: daily reminder (D59)**: one notification a day with the
  verse of the day, set in Settings; backs off after 3 days, stops after 7.
- **In progress: swipes chain like a gallery (D54)**: a quick second swipe
  moves on at once in Simple, Full and the verse screen (after code 28).
- **UI guard false alarms fixed**: 92 stale failure images in
  `test/failures/` (committed with PR 22) made every PR comment show the
  same 23 "changed without approval" Simple pairs. Removed, ignored in git,
  and the guard now reads only images from its own run.
- **Live with closed testers: code 25** (1.1.19, Verse of the day, D48).
  Nabarun confirmed it on 11 Dec.
- **Built, ready to upload: code 28** (1.1.23, 11 Dec): PRs #51, #53, #54
  and #55 (smooth Verse of the day, Listen stops on a new verse, Hindi and
  Bengali chips Sanskrit + Plain, Full view bar on every reading screen).
  Codes 26 and 27 were skipped.
- Tester count: 6 on the list when last checked (8 Dec); not verified since.
  Production access needs 12 or more opted in for 14 days in a row.

## Done
- D65 (12 Dec): Chapters title the same in Simple and Full view; the
  view diff (D57) now finds no Simple/Full differences.
- D52 (11 Dec): Full view's bar on every reading screen; screen-map test
  walks every way into a verse in both views and all languages.
- D51 (11 Dec): translation chips follow the language; Hindi and Bengali
  show Sanskrit and Plain only.
- Planning docs, design mockups and the decisions log (D1 to D54) on main.
- Code 26 main-paths review (11 Dec): 36 view, language, theme and size
  combinations stepped through with no layout errors. Fixed: Full view's
  Verse of the day kept playing the old verse after Next, Previous, a swipe
  or Today (`test/listen_follows_verse_test.dart`); the Listen notification
  icon is now kept in shrunk release builds (`res/raw/keep.xml`).
- UI design document (D34): `docs/DESIGN.md` and a clickable screen map
  (https://claude.ai/artifact/TZ9n9tUExirqfCYSTGBWRk).
- Verse dataset (PR #1): 700 verses plus 13.0 in Devanagari, Bengali script
  and IAST; our own Faithful and Plain English; Besant 1922 as the credited
  classic; Wisdom path tags; reading groups.
- Flutter app (PR #2, #3): Welcome (Simple or Full), both home screens,
  verse screen, Settings, UI text in English, Hindi and Bengali, fanned
  script-card language button.
- Play developer account active; app created (D12); signed bundle builds on
  GitHub Actions (D13); all 11 Play setup tasks done (D14); closed test
  live in all 178 countries (D15).
- First phone test: 11 fixes (PR #10, D17). Meaning-first layout (PR #11,
  D18).
- In-app update banner (PR #12, D19).
- Every app change merged to main is built and uploaded to the closed test
  automatically (PR #13, D20).
- Emulator tests on GitHub Actions across screen sizes (PR #9, D16).
- Second phone test: resume at the last verse, swipe in Simple view, one
  text size control, favourites, meaning-first verse lists, no clipped
  labels on small phones (PR #14, D21).
- Hindi and Bengali Plain meanings for all 700 verses (PR #15, D22). Drafts,
  awaiting the scholar's review.
- UX review panel changes (PR #16, D23): "Read the verse" as the main
  button, bottom bar Today / Read / Feelings, Feelings list with the
  Tele-MANAS helpline, reading counts after 8 seconds, AA colour contrast.
- Round 56 px header buttons in both views, no captions, and a page-like
  swipe that follows the finger (PR #17, D25, merged 9 Dec).
- UI guard (PR #19, D27): design lock test, 85 golden screenshots, before/
  after pictures on every PR; app stays 600 dp wide on tablets. 40 older
  breaks of the D23 sizes are listed in the test (fixing them needs
  Nabarun's OK). Version names (D28): a new name for every Play build.
- One-time swipe hint on Simple and the verse screen (PR #25, D30).
- First-use tips and pinch to resize text (PR #33, D41).
- One verse screen everywhere (PR #43, D46); Simple view walks a whole
  passage or Favourites (PR #47).
- Verse of the day: one complete verse a day with Previous, Next and swipe;
  tips switch and app version in Settings (PR #50, D48; code 25). Smooth
  slide and swipe anywhere (PR #51; code 26).
- App screenshots in `docs/screenshots/` (from 8 Dec, before PRs 10 to 16).

## In progress
- D63 (12 Dec): full-bleed pictures on every verse screen, picture never
  above 1.5x, parallax and fade on scroll, text contrast tested. Branch
  claude/full-bleed-179709601019393, PR waiting on Nabarun's OK on pictures.
- D56 (12 Dec): one frame for every verse screen: shared header (28 px title,
  pinned in Full), no card around Full's Daily verse, the same margins,
  picture corners and text sizes from `lib/widgets/verse_frame.dart`.
  Guard: parity test measures header, margins, picture, text size, card.
  Branch claude/project-thread-hpf5f1, waiting on Nabarun's OK on pictures.
- D55 (12 Dec): Verse of the day loses "Read the verse" and "Today" (both
  views); Full's Previous, Next and Listen pinned like Simple; the card
  counts as read after 8 s. Tests: no card button repeats the card
  (screen map), Simple/Full control placement (parity). Plus the 12 screen
  sweep fixes (D55 list). Approved by Nabarun 12 Dec; PR 61 merging. Code
  29 held; next build bundles all 12 Dec fixes, notes since code 28.
- Speed audit (11 Dec): small changes (star, verse marked read, Listen
  start) no longer rebuild the whole app; audio index written once per
  burst of downloads. Guard: `test/perf_test.dart`. PR open.
- Code 26 (1.1.20): built, waiting on review (see above).
- Verse of the day (D48): the daily list of 150 items waits for the
  scholar's review.
- PR #32: audio loudness tools (`tools/audio/`, D38), open.
- PR for D49: docs freshness check (this rule), open.
- PR #8: store listing text, privacy policy and graphics into the repo, open.
- Recruiting testers: need 12+ opted in for 14 days.
- Emulator robot (D53): taps every button in Simple and Full view on two
  emulators; manual, report-only, run before releases with many visual changes.

## Audio (Listen) so far
- Listen and the Cloudflare side (D42) first shipped in code 21 (10 Dec).
  On R2 (checked live 11 Dec): spoken and chanted Sanskrit, English, Hindi
  and Bengali, 701 files each, plus the tanpura background (D43).
- Every file normalised to -16 LUFS and checked by the loudness gate (D38).
  Spoken Sanskrit by Aryan is the default, the chant an option (D39);
  Bengali in Nabarun's own cloned voice (D40).
- Since code 21: saved verses play at once offline (PR #42), Listen keeps
  playing after leaving the app with Pause and Stop and shows a progress
  line (PR #44, D47), Resume after a call or unplugged headphones (PR #48),
  first Listen never waits long for the audio list (PR #46).

## Open items (not started)
- None beyond the Next list.

## Next
- After 14 days with 12+ testers: apply for production access.
- Scholar review of the English, Hindi and Bengali, chapter by chapter.
- Everyday English and word meanings; Faithful Hindi and Bengali.
- Gita Jayanti, Sun 20 Dec 2026: announce and recruit more testers.

## Housekeeping
- PR #4 (test APK workflow) is superseded: `build-apk.yml` reached main
  through PR #6. It can be closed.
- The screenshots below predate PRs 10 to 16 and need refreshing.

## Pending decisions
- On-device build route (how test APKs are built on the PC).

## Screenshots (8 Dec 2026)
From the app on main, rendered by `flutter test test/screenshots_test.dart`.
They use the small test sample, hence the "Test build" notice. All files are
in `docs/screenshots/`.

| Welcome | Full home (dark) | Full home (light) |
|---|---|---|
| <img src="screenshots/1-welcome.png" width="240"> | <img src="screenshots/2-full-home.png" width="240"> | <img src="screenshots/6-full-home-light.png" width="240"> |

| Verse (dark) | Verse (light) | Read: Wisdom path |
|---|---|---|
| <img src="screenshots/3-verse.png" width="240"> | <img src="screenshots/8-verse-light.png" width="240"> | <img src="screenshots/9-read-wisdom-path.png" width="240"> |

| Simple, Bengali (dark) | Simple, Bengali (light) | Simple, English |
|---|---|---|
| <img src="screenshots/4-simple-bengali.png" width="240"> | <img src="screenshots/7-simple-bengali-light.png" width="240"> | <img src="screenshots/5-simple-english.png" width="240"> |

Language button (three fanned script cards):
<img src="screenshots/language-button-cards-dark.png" width="200">
<img src="screenshots/language-button-cards-light.png" width="200">
<img src="screenshots/language-button-cards-simple.png" width="200">
