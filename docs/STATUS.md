# Status: where things stand

Updated 2 Jan 2027 (IST). Update this file whenever work lands or starts.
Locked decisions live in `docs/DECISIONS.md`; this file is progress only.
Rule: write only what was checked. Anything not checked says "not verified".
Kept current by checks, not memory (D49): a PR that changes `lib/` fails
unless it updates this file, and every Play bundle build writes its code
and version into the "Latest build" line below.

## Where we are (checked 25 Dec 2026)
**Shashwat is public on Google Play** since 24 Dec 2026, with code 45
(1.1.71), after production access was granted (applied for 23 Dec).
Store page: https://play.google.com/store/apps/details?id=in.shashwat.gita
(not opened from here; public status as reported in the project chat).

<!-- build:latest -->
- **Latest build: code 51** (1.1.85, 2 Jan 2027). Built and not uploaded yet (upload the .aab by hand); testers get it after Google's review.
<!-- /build:latest -->
- **Live on Play: code 48** (1.1.77). Checked 25 Dec, 15:33 UTC: the public
  page is dated 25 Dec and its "What's new" lists the changes of code 48; the
  page itself shows no version number. The build line above is written by
  the build itself, before upload, so it always says "not uploaded yet".
- Codes 46 and 47 were skipped. **Code 49** (1.1.81, main 4b9db6b) is on the
  closed test and on Nabarun's phone (his word, 25 Dec 17:44 UTC). It stays
  on the closed test and will NOT go to Production (his call, 17:58 UTC). Player tests on 4b9db6b all passed (run 51810557329).
  The one-verse Bengali trial (1.44) is live and checked by him on 49.
- **Next release: code 50, for the closed test and then Production.** Its
  contents: PR 123 (tablet layout, merged) and a Bengali audio change still to
  be built (new recordings get their own place that only 50 and later read).
  Not built yet. Notes: since 49 for the closed test, and since 48 for
  Production, because the public goes straight from 48 to 50.

## Known issues (moved to the next release by Nabarun, 25 Dec)
- Android 13 test phone, run 51803390472 on a9ac29a: once, pulling out the
  headphones as the verse changed left the sound on (11 of 12), and swiping
  the app away did not stop Listen. The rerun passed both, and so did the
  same test on code 48 (run 51808796043), so it was not reproduced. Not a
  confirmed fault; it passed again on 4b9db6b. Watch the next player runs.

## In progress
- For code 52: Living Listen (D123), the picture on the whole screen while
  Listen plays, with a Settings switch. Built and tested here, in both views;
  waiting for Nabarun's OK on the real screens. Not yet on a real phone: how
  smooth it is on a cheap one, and what an hour of it does to the battery.
- For code 52: the first open asks only for the language, then shows today's
  verse in Simple view, with one tip about Full view on day 3 (D120). Checked
  by tests, not yet on a real phone.
- For code 52, public before 23 January: a small card on festivals (D118). Built
  and tested here; waiting for Nabarun's OK on the real screens. Open: check
  Saraswati Puja 2028 against the West Bengal holiday list when it is out, and
  add the years after 2029.
- For code 52: the home screen widget with today's verse (D122), look chosen by
  Nabarun on 2 Jan 2027. Checked on test phones; not yet on a real phone.
- For the release after code 50: three faults from the bug hunt of 26 Dec are
  fixed (PR 127): verse numbers on one line (D114), Download all carries
  on after a lost connection (D115), Settings with a screen reader (D116).
  Approved by Nabarun on 26 Dec, for code 51. Checked by tests; the
  download also on a test phone (Android 14, 25 s without a connection: 6 of 6
  went on to all 1,403 files). Not yet on a real phone.
- For code 49: Listen after the sleep timer goes on to the next verse (D111),
  his find on code 48; PR open.
- For code 49: the message sent with a shared verse has the Play Store link,
  and the name sits beside the verse number on the picture (D110). Approved by
  Nabarun on 25 Dec. Not verified in WhatsApp or Facebook on a real phone.
- For the release after code 49: the layout for 10 and 11-inch tablets (D109),
  approved by Nabarun and merged on 25 Dec (PR 123). Not tried on a real tablet.
- Tablet pictures for the Play Store (25 Dec), made by
  `tools/store/screens_test.dart`: the 7-inch ones and the new banner went to
  Google for review on 25 Dec with code 49 (closed test);
  the eight 10-inch ones are taken again from the D109 layout and go on Play
  with the release after code 49.
- New Play Store screenshots from the current app (25 Dec): eight pictures
  made with `tools/store/`, and new listing text (`store/listing.md`), both
  approved by Nabarun. **Live** on the public Store page since 25 Dec (checked
  15:33 UTC: new text, eight pictures).
- For the release after code 48: saved audio that was re-recorded is
  replaced on Wi-Fi, and the old take plays offline (D107). Not verified on a
  real phone.
- For code 50: every app version keeps its own list of recordings, so new ones
  never disturb codes 45 to 49 (D112), and Download all works on mobile data
  (D113). A new phone falls back to the older list while the new one is missing.
  Not verified on a real phone. The Worker must be deployed and the
  recordings uploaded (`manifest-2.json`) before a phone gets this build.
- Bengali meanings made again in Nabarun's voice (D108): all 701 done, 693 pass
  every check, and their word timings are in the app. Only code 50 and later
  play them (D112).
- Open: বলে in 8.3 is still a little long (170 ms; trimming it closes the "o"),
  and মরে in 2.20 and করে in 5.16 are 105 to 110 ms.
- Open: one doubtful word each in 3.24, 6.46, 10.30, 13.20, 14.15, 17.5, 18.11
  and 18.27 of the new Bengali audio (D108).
- For the release after code 46: "Off, meaning only" under
  Sanskrit reading, so Listen reads just the meaning (D104, PR 113).
  Nabarun approved the Settings pictures on 25 Dec. Not verified on a real phone.
- Also for the release after code 46: the header stays readable while the
  page scrolls (D105), and the picture shows through behind it (D106). Not verified on a real phone.
- Code 46 (built 25 Dec, main 7dc2fe1, not uploaded yet): the page follows the word Listen
  reads, with softer movement (D100, PR 110); word times for the 13 Bengali
  verses that had none (D103); the Daily verse plays on for 5 minutes with
  the tanpura between verses (D101, PR 112); Listen waits for a lost
  connection, stays paused on a swipe, follows its switch at once, and
  stops when a passage opens over it (D102, PR 111). Tests and emulators
  only; not verified on a real phone.
- From the 22 Dec pre-launch review, not verified as done: Data safety
  answers match the privacy policy; GitHub secret scanning, push
  protection and Dependabot alerts.
- Verse of the day list (D48) and all translations wait for the scholar.
- Planned, not built: tips; a short help page for readers (D95). See
  `docs/guide/owner-4-not-built-and-unchecked.md`.

## Done
- 24 Dec: **public on Google Play with code 45** (1.1.71): "Listen
  continuously" switched on once for everyone (D99, PR 108); Simple view
  stays on its day while Listen plays past midnight.
- Codes 41 to 44 (23 Dec): continuous listening with its sleep timer (D93,
  PR 103, fixes PR 104), on by default (D98); the phone's player with a
  moving bar, Previous and Next and the chapter name (D92, PR 94); calls,
  headphones and other apps' sound pause Listen cleanly and keep Android's
  background protection (D92, D97).
- 23 Dec: foreground service (media playback) declaration with its video
  submitted in Play Console (Nabarun's screenshot); production access
  applied for at 08:47 IST.
- 18 to 19 Dec, all merged: one row of verse controls (D73, PR 76),
  smoother swipes with no blink (D79, PR 79), reader changes from
  ChatGPT's review (D68, PR 73), "Simple view" on every Full verse screen
  (D71, PR 75), full-bleed shared picture (D69, PR 71).
- 23 Dec, for the build after code 41: the "Download all audio" bar is solid
  for what is done and pale for what is left (D96, approved by Nabarun).
- 23 Dec: the complete manual, `docs/GUIDE.md` with `docs/guide/`: 22
  lessons with pictures from the real app, an owner's part, and a coverage
  table checked by `tools/guide/check.py`.
- Code 40 (22 Dec, PRs #89 to #93): privacy policy in the app (D89),
  gentler verse picks (D88), Download all restarts cleanly, the phone's
  player in the shade and lock screen (D90) looking like Shashwat (D91).
- 22 Dec (PR #90, for code 38): privacy policy inside the app, in Settings,
  and a corrections email in About the texts, both with tappable links
  (D89, approved by Nabarun).
- 22 Dec: gentler verse picks (D88): 9 swaps in Feelings, 18 in the daily
  verse. Approved by Nabarun; goes in the next build.
- 19 to 20 Dec, all merged (checked on GitHub 22 Dec): D80 review
  pictures (PR #81), D81 laid on top (#82), D83 speaker line and midnight
  refresh (#83), D82 words light up (#84), D85 search (#86), D87 Back goes
  home (#87), Daily verse as pages (#88); 18 Dec items D68 (#73), D69
  (#71), D71 (#75), D72 (#74).
- 19 Dec: PR #77 (D74 chapter packs, D75 same daily verse) and PR #78
  (D77 review bug fixes) merged. Worker deployed and 90 packs (136 MB)
  plus the manifest uploaded from Nabarun's PC, read back through the
  Worker: 90 packs, 5 sets x 701 files, en/02 checksum matches. One pack
  1.9 s, one verse 0.7 s from Kolkata.
- D70 (18 Dec, PR #72, next build): Bengali digits drawn from Noto Sans
  Bengali so ১ is full height; "Download all audio" resumes its saved
  percentage.
- Code 32 (12 Dec): daily reminder (D59), share a verse as a picture
  (D60), the chapter wheel spoke draws itself (D61), Settings ordered by
  need (D62, PR #66), full-bleed pictures (D63, PR #67), one Chapters title
  (D65, PR #65), one frame for every verse screen (D56, PR #63), release
  build compiles against Android 37 (PR #69).
- Codes 29 and 30 (12 Dec): swipes chain like a gallery (D54, PR #58),
  faster taps (speed audit, PR #59), Verse of the day like Simple view
  (D55, PR #61).
- Review checks (D57, PR #64): Simple vs Full diff, every control earns its
  place, replay of Nabarun's past finds. Test-only.
- Emulator robot (D53, PR #57): taps every button in both views; manual,
  report-only, run before releases with many visual changes.
- UI guard false alarms fixed (PR #60): stale failure images removed.
- Docs freshness check (D49, PR #52).
- Code 28 (11 Dec): PRs #51, #53, #54, #55. Codes 26 and 27 were skipped.
- D64 (12 Dec): the translation switch stays under the meaning (no change).
- D52 (11 Dec): Full view's bar on every reading screen; screen-map test
  walks every way into a verse in both views and all languages.
- D51 (11 Dec): translation chips follow the language; Hindi and Bengali
  show Sanskrit and Plain only.
- Planning docs, design mockups and the decisions log (D1 to D67, D70) on main; D68, D69, D71
  and D72 arrive with their PRs.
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
- Flutter app (PR #2, #3): Welcome (language only since D120), both home screens,
  verse screen, Settings, UI text in English, Hindi and Bengali, fanned
  script-card language button.
- Play developer account active; app created (D12); signed bundle builds on
  GitHub Actions (D13); all 11 Play setup tasks done (D14); closed test
  live in all 178 countries (D15).
- First phone test: 11 fixes (PR #10, D17). Meaning-first layout (PR #11,
  D18).
- In-app update banner (PR #12, D19).
- Automatic upload on every merge (PR #13, D20); replaced on 10 Dec by
  bundles built by hand (D37).
- Emulator tests on GitHub Actions across screen sizes (PR #9, D16); by
  hand only since D37.
- Second phone test: resume at the last verse, swipe in Simple view, one
  text size control, favourites, meaning-first verse lists, no clipped
  labels on small phones (PR #14, D21).
- Hindi and Bengali Plain meanings for all 700 verses (PR #15, D22). Drafts,
  awaiting the scholar's review.
- UX review panel changes (PR #16, D23): bottom bar (now Verse of the day
  / Read / Feelings, D48), Feelings list with the Tele-MANAS helpline,
  reading counts after 8 seconds, AA colour contrast. "Read the verse" was
  removed later (D55).
- Round 56 px header buttons in both views, no captions, and a page-like
  swipe that follows the finger (PR #17, D25, merged 9 Dec).
- UI guard (PR #19, D27): design lock test, golden screenshots (91 on
  17 Dec), before/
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

## Open pull requests (checked 25 Dec)
- PR #85: decision only, header buttons stay as they are.
- PR #32: audio loudness tools (`tools/audio/`, D38).
- PR #8: store listing text, privacy policy and graphics.
- PR #4 is superseded by PR #6 and can be closed.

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
- For code 52 (D119): Living Listen and the Gita in 18 days (the first open is
  built, D120).
- Scholar review of the English, Hindi and Bengali, chapter by chapter.
- Faithful Hindi and Bengali. (Everyday and word meanings: decided against, D117.)

## Housekeeping
- The screenshots below are from 8 Dec and show the old screens (Today
  tab, "Read the verse", small pictures). The current look is in the UI
  guard's pictures, `test/goldens/`, and the screen map linked above.

## Pending decisions
- On-device build route (how test APKs are built on the PC).

## Screenshots (8 Dec 2026, out of date: see `test/goldens/`)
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
