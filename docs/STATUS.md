# Status: where things stand

Updated 23 Dec 2026 (IST). Update this file whenever work lands or starts.
Locked decisions live in `docs/DECISIONS.md`; this file is progress only.
Rule: write only what was checked. Anything not checked says "not verified".
Kept current by checks, not memory (D49): a PR that changes `lib/` fails
unless it updates this file, and every Play bundle build writes its code
and version into the "Latest build" line below.

## Where we are (checked 23 Dec 2026)
The app is in a **closed test on Google Play**, not public yet.
**Production access applied for on 23 Dec, 08:47 IST** (Google: "usually
7 days or less"). Opt-in link:
https://play.google.com/apps/testing/in.shashwat.gita

<!-- build:latest -->
- **Latest build: code 45** (1.1.71, 24 Dec 2026). Built and not uploaded yet (upload the .aab by hand); testers get it after Google's review.
<!-- /build:latest -->
- **Live with testers: code 40** (1.1.62), uploaded by Nabarun 23 Dec and
  on his phone; the player shows in the shade and on the lock screen (his
  check). Codes 38 and 39 were never uploaded; the next notes start after 40.
- Testers: 12 opted in for 13 days on 22 Dec (his Play dashboard), then all
  three production steps green on 23 Dec.

## In progress
- For the release after the one with D100 to D103: "Off, meaning only" under
  Sanskrit reading, so Listen reads just the meaning (D104). Waiting for
  Nabarun's OK on the Settings pictures. Not verified on a real phone.
- For the release after code 45: the page follows the word Listen reads
  (D100, Nabarun's find of 24 Dec on code 45); movement made
  softer after he found it jerky, and locked by him on 25 Dec (PR 110). Not verified on a real
  phone yet. Same PR: word times for the 13 Bengali verses that had none
  (D103), so all 701 light up in each language.
- For the update after code 45: the Daily verse plays on for 5 minutes
  (D101), tanpura carrying on between verses; merged (PR 112).
- For the build after code 45: Listen waits for a lost connection instead of
  skipping verses, stays paused on a swipe, follows its Settings switch at
  once, and stops when a passage is opened over it (D102). Tests only, not
  verified on a real phone.
- For code 45: "Listen continuously" switched on once for everyone (D99),
  and Simple view staying on its day while Listen plays past midnight.
- For the release after code 43: "Listen continuously" on by default (D98),
  tip reworded, mobile data no longer pulls whole chapter packs; draft PR,
  waiting for Nabarun's OK on the pictures (project files
  play-on/default-on/).
- For code 43: continuous listening with its sleep timer (D93), built on
  branch `claude/project-thread-zwoglm`: Settings switch, "Listen to this
  chapter", the split Listen button with time left and the moon, the
  phone's player line "18 min left · Shashwat". Merged (PR 103). Release
  check finds of 23 Dec in a follow-up PR: the shade Pause failure was the
  test script on the lock screen (fixed there); Back on the moon's sheet and
  on the tip now have tests; the emulator log times each Listen tap. Not
  verified on a real phone yet.
- After code 41, for the next build: headphones out or a call exactly
  between two verses paused only the tanpura, not the voice; fixed, with
  tests (D92). Found by repeating a failed check of the code 41 walkthrough.
- For the release after code 42: headphones out right after a call twice left
  a sound on (test phones, 23 Dec). Not seen again in 98 repeats, cause not
  found; the pause now also stops a voice that starts by itself, every order
  has a test, and the player check logs both sounds (D92).
- A press of Next missed on the Android 16 lock screen is Android's guard
  against accidental touches, not the app (D92).
- PR #94, in code 41: the phone's player has a moving bar that can
  be dragged, Previous and Next instead of Stop, and the chapter's name
  (D92, approved by Nabarun on 23 Dec from pictures and a video).
- For the release after code 42: a call or another app's sound no longer
  costs Listen Android's protection in the background; without it an Android
  17 test phone silenced Listen after a call (D97).
- Nabarun's to do on Play: the foreground service (media playback)
  declaration with a short video of Listen and its player, on code 40.
- From the 22 Dec pre-launch review, not verified as done: Data safety
  answers to match the privacy policy; GitHub secret scanning, push
  protection and Dependabot alerts. Nabarun says the hosted privacy policy
  page is updated (22 Dec; the public page not checked here).
- Verse of the day list (D48) and all translations wait for the scholar.
- Planned for after launch, not built: tips. See
  `docs/guide/owner-4-not-built-and-unchecked.md`.

## Done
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
- Flutter app (PR #2, #3): Welcome (Simple or Full), both home screens,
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

## In progress
- Smoother swipes and no blink as a verse lands (19 Dec, his report of a
  half-line flicker): each slide used to throw away the verse on screen
  and build it again as it started and as it landed, and the new copy's
  bottom fade came a frame late (half a line showed unfaded for one
  frame). The Full verse screen also rebuilt both verses halfway through
  each slide (885 widgets in one frame, now 268). Guards in
  `test/perf_test.dart`. Also no dimming while verses slide (D79, his
  call 19 Dec, OK on pictures). PR 79, merging.
- One row of verse controls (D73, 18 Dec): [<] Listen [>] pinned, see-through arrows on the picture, view link under Listen, Full's bar hides while reading down, Shashwat header, chapter name on the label, no own credit or Read together lines. PR 76, waiting for Nabarun's OK.
- Faster Previous/Next (18 Dec, his 13 Dec report): the full-bleed
  picture's faded band is baked once per verse instead of a layer and
  fades every frame, and Simple's Next no longer rebuilds both verses
  mid-slide. Guards in `test/perf_test.dart`. Side margins stay at 20 dp
  (he preferred them after seeing 16 and 12 dp).
- Reader changes from ChatGPT's review (D68, 18 Dec): more meaning at big
  text, Pause, Continue on Read, "Every verse" path. PR open.
- "Simple view" under Listen on every Full verse screen (D71, 18 Dec): PR 75,
  approved by Nabarun 18 Dec, merging.
- Shared verse picture, full bleed at 9:16 (D69, 18 Dec): PR 71, approved
  by Nabarun 18 Dec, merging.
- Verse of the day (D48): the daily list of 150 items waits for the
  scholar's review.
- Recruiting testers: need 12+ opted in for 14 days.

## Open pull requests (checked 23 Dec)
- PR #94: player progress bar, Previous and Next (in progress).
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
- When Google approves production access: release to production.
- Scholar review of the English, Hindi and Bengali, chapter by chapter.
- Everyday English and word meanings; Faithful Hindi and Bengali.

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
