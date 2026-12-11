# Status: where things stand

Updated 10 Dec 2026 evening (IST). Update this file whenever work lands or starts.
Locked decisions live in `docs/DECISIONS.md`; this file is progress only.

## Where we are (10 Dec 2026)
The app is in a **closed test on Google Play**, not public yet. Opt-in link:
https://play.google.com/apps/testing/in.shashwat.gita

- Build 11 (version 1.0.1, everything up to PR #16) was uploaded
  automatically to "Closed testing - Alpha" and is saved there, waiting for
  Nabarun to send it for review in Play Console.
- Pre-launch report and Protected with Play: no failures. The optional
  Play Integrity and device checks were deliberately left off (D24).
- Tester count: 6 on the list. Production access needs 12 or more opted in
  for 14 days in a row, so the 14-day clock matters most now.

## Done
- Code 26 main-paths review (11 Dec): 36 view, language, theme and size
  combinations stepped through with no layout errors. Fixed: Full view's
  Verse of the day kept playing the old verse after Next, Previous, a swipe
  or Today (`test/listen_follows_verse_test.dart`); the Listen notification
  icon is now kept in shrunk release builds (`res/raw/keep.xml`).
- Planning docs, design mockups and the decisions log (D1 to D43) on main.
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
- App screenshots in `docs/screenshots/` (from 8 Dec, before PRs 10 to 16).

## In progress
- Verse of the day (D48) shipped in code 25; smooth slide, swipe anywhere
  and lighter layout: pull request for code 26. Daily list of 150 items awaits the scholar's review.
- One verse screen (D46) and D45 (simpler Chapters, Wisdom path default)
  merged for code 23; D44 shipped in code 22. Code 23 review blocker B2
  (Simple view walks a whole passage or Favourites): pull request open.
- First-use hints and pinch to resize text (D41): pull request open,
  waiting for Nabarun's OK on the before/after pictures.
- Listen audio (D31, D33): all 700 verses to be rendered on Hugging Face
  (about $8), stored on Cloudflare R2 (Standard class, free tier), fetched
  per verse then per chapter, kept offline. Settings gets "Download all
  audio" and "Delete downloaded audio"; a gentle note when volume is low.
  Render of all 700 verses (chant, English, Hindi) done 10 Dec (2,103
  files, about $8.60). Hindi was found far too quiet, so every file was
  re-normalised to -16 LUFS and every batch now passes a loudness gate
  (D38, PR #32). Hindi fix done.
  Sanskrit (D39): Aryan's spoken Sanskrit is the default, the Vagdhenu
  chant an option in Settings; render of all 701 on Hugging Face (about $3).
  Bengali (D40): Nabarun's own voice cloned with IndicF5; render of all
  701 on Hugging Face (about $3).
  Grouped pages play chant then meaning, verse by verse (D31).
  Background sound: tanpura drone, about 20 dB under the voice (D43).
  Listen in the app and the Cloudflare side (D42): live in code 21.
  On R2 (checked live 11 Dec): spoken and chanted Sanskrit, English, Hindi
  and Bengali 701 each, plus the tanpura background.
  Fixes after code 21 in code 22 (tapped verse first, retries, progress);
  PR #42 (merged 11 Dec): saved verses play at once offline, reinstall
  starts fresh. In progress (D47): progress line on the Listen button and
  playing on after leaving the app with notification controls; needs the
  Play foreground-service declaration before upload.
- PR #33: first-use tips for the language and text size buttons, and pinch
  to change text size (D41). Waiting for Nabarun's OK on the before/after
  pictures.
- Code 21 (1.1.8, first audio build: Listen, tips, pinch) uploaded to the closed test 10 Dec 2026. Codes 18 to 20 never went to Play.
- Release notes with every build (D32): `docs/CHANGELOG.md`, PR check, build files notes per code. Play has code 21; next notes are cumulative from 21.
- Picture cards (D26): 2:1 slots merged (PR #18). All 108 launch cards
  picked by hand and bundled in the app (PR #22, assets/cards, 4.9 MB WebP).
  Gallery: https://claude.ai/artifact/WUHWsFXRywYTEHT4MTm5y1 . Chapter
  chapter murals (18 x 5 speaker variations, approved 9 Dec) now show on every other verse.
- Build 11 in the closed test: waiting for Nabarun to submit it for review.
- PR #8: store listing text, privacy policy and graphics into the repo.
- ChatGPT review fixes (D29, PR on top of #18): reading groups as one page
  in Full view, full passage on the Wisdom path, smaller picture at big text
  on short screens, dimmer picture in dark mode, 18.66 and 16.5 "do not
  grieve" in Hindi and Bengali. Waiting for Nabarun's `ui-approved`.
- Recruiting testers: 6 now, need 12+ opted in for 14 days.
- Version 1.1.0 (code 13, PRs 17 and 19) is built: the bundle is in the
  "Build Play bundle" run 13 artifacts. Automatic upload (D20) is not set
  up yet (secret PLAY_SERVICE_ACCOUNT_JSON missing, docs/PLAY-AUTO-UPLOAD.md),
  so it needs uploading by hand.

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
