# Status: where things stand

Updated 8 Dec 2026 (IST). Update this file whenever work lands or starts.
Locked decisions live in `docs/DECISIONS.md`; this file is progress only.

## Where we are (8 Dec 2026)
The app is in a **closed test on Google Play**, not public yet. Release
"1.0.0 closed test" (version code 3) was approved by Google on 8 Dec and is
live for testers. Opt-in link:
https://play.google.com/apps/testing/in.shashwat.gita

Tester count: 6 on the list. Production access needs 12 or more opted in
for 14 days in a row, so the 14-day clock matters most now.

## Done
- Planning docs, design mockups and the decisions log (D1 to D18; D16 arrives with PR #9) on main.
- Verse dataset merged (PR #1): 700 verses plus 13.0 in Devanagari, Bengali
  script and IAST; our own Faithful and Plain English for every verse;
  Besant 1922 as the credited classic; Wisdom path tags; reading groups.
- Flutter app skeleton merged (PR #2): Welcome (Simple or Full), both home
  screens, verse screen, Settings, UI text in English, Hindi and Bengali.
  The app bundles `data/gita.json` directly.
- Language button redrawn as three fanned script cards (PR #3).
- App screenshots in `docs/screenshots/`, shown at the end of this file.
- Google Play developer account verified and fully active.
- App created in Play Console, package `in.shashwat.gita` (D12, PR #5).
- Signed Play bundle (.aab) built by GitHub Actions with our upload key
  (D13, PR #6 and #7). GitHub Actions is on: test APK on every push to main.
- All 11 Play setup tasks done: no ads, no sign-in, audience 13+, no data
  collected, Books & reference, privacy policy, store graphics with the
  brass diya icon, AI-made assets declared (D14).
- Closed test track set up for all 178 countries; first release approved
  and live (D15).
- Nabarun installed the Play build on his phone and reported 11 UI issues.
- All 11 fixed and merged (PR #10, D17): diya launcher icon, steady two-line
  verse heading, pada line breaks, "Listen · coming soon", per-verse
  pictures, "translation coming soon" note for Bengali and Hindi, passages
  for every verse. Version 1.0.1.
- Meaning-first verse layout merged (PR #11, D18): translation first,
  Sanskrit collapsed to its first line with "Show full verse", Settings
  switch "Always show full Sanskrit", smaller Simple home banner.

## In progress
- UX review panel changes (D23), on branch claude/project-thread-1c1mon, built
  on top of the second phone-test fixes (PR 14). Merge after PR 14. Before and
  after screens: ux-review-2026-12/before-after in the project files.
- Second phone test (1.0.1): 11 issues from Nabarun plus 5 from the emulator
  run, fixed in one PR (D21): resume at the last verse, swipe, text size with
  a visible level in both views, Simple view for any verse, meaning-first
  verse lists, favourites, chapter card opens the Read tab, even header
  buttons, no clipped labels on small phones with big text.
- Hindi and Bengali Plain meanings for all 700 verses (D22): Claude writing
  them chapter by chapter, then scholar review. Until then both languages
  show English with a note.
- Version 1.0.1 (code 7, PRs 10 to 13) sent to Google for review on the
  closed test, 8 Dec.
- In-app update banner (D19, PR #12) and automatic upload to the closed
  test (D20, PR #13) merged. Auto upload waits for the one-time service
  account setup (docs/PLAY-AUTO-UPLOAD.md).
- PR #9: emulator tests on GitHub Actions across screen sizes (D16). Also
  merged into the D21 fix branch so its run checks those fixes.
- PR #8: store listing text, privacy policy and graphics into the repo.
- Recruiting testers: 6 now, need 12+ opted in for 14 days.

## Next
- After 14 days with 12+ testers: apply for production access.
- Scholar review of the English, chapter by chapter.
- Everyday English and word meanings. Hindi and Bengali Plain meanings and
  chapter names are done (D22, PR #15) but are drafts awaiting the scholar's review.
- Gita Jayanti, Sun 20 Dec 2026: announce and recruit more testers.

## Housekeeping
- PR #4 (test APK workflow) is superseded: `build-apk.yml` already reached
  main through PR #6. It can be closed.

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
