# Status: where things stand

Updated 8 Dec 2026 (IST). Update this file whenever work lands or starts.
Locked decisions live in `docs/DECISIONS.md`; this file is progress only.

## Done
- Planning docs, design mockups and the decisions log (D1 to D12) on main.
- Verse dataset merged (PR #1): 700 verses plus 13.0 in Devanagari, Bengali
  script and IAST; our own Faithful and Plain English for every verse;
  Besant 1922 as the credited classic; Wisdom path tags; reading groups.
- Flutter app skeleton merged (PR #2): Welcome (Simple or Full), both home
  screens, verse screen, Settings, UI text in English, Hindi and Bengali.
  The app bundles `data/gita.json` directly.
- Language button redrawn as three fanned script cards (PR #3).
- App screenshots in `docs/screenshots/`, shown at the end of this file.
- Google Play developer account verified and active (8 Dec 2026).
- App created in Play Console, package `in.shashwat.gita` (D12, PR #5).

## In progress
- Emulator tests on GitHub Actions (D14): two Android emulators walk through
  the app on every app PR and save a screenshot of each step. First runs
  find the verse heading jumping between verses in Bengali and Hindi
  (being fixed in the phone-issues PR).
- PR #4: GitHub Actions CI (analyze and test on every PR) and a test APK
  on every push to main. Waiting for Actions to be enabled on the repo.
- A signed, Play-ready release bundle (.aab) for internal testing.

## Next
- Internal testing on Play, then a closed test (12+ testers for 14 days)
  before applying for production access.
- Store listing and the Play content forms (not started).
- Scholar review of the English, chapter by chapter.
- Hindi and Bengali translations, Everyday English, word meanings.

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
