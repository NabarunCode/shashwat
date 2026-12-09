# Status: where things stand

Updated 9 Dec 2026 (IST). Update this file whenever work lands or starts.
Locked decisions live in `docs/DECISIONS.md`; this file is progress only.

## Where we are (9 Dec 2026)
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
- Planning docs, design mockups and the decisions log (D1 to D24) on main.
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
- App screenshots in `docs/screenshots/` (from 8 Dec, before PRs 10 to 16).

## In progress
<<<<<<< HEAD
- Picture-card prompt pack (D26): locked style, settings, ComfyUI workflow
  and prompts for the 108 launch verses in `design/picture-cards/`. Muted
  halftone style chosen 9 Dec; picture slots changed to 2:1 in the app
  (PR #18). Next: pick the model (Qwen-Image leads), fix 2.58 with an edit
  model, then the pilot and style LoRA.
=======
- Round header buttons in Simple view and a fluid, page-like swipe (D25),
  branch claude/project-thread-n1bbx9. Before and after screens:
  header-swipe-2026-12 in the project files.
>>>>>>> origin/main
- Build 11 in the closed test: waiting for Nabarun to submit it for review.
- PR #8: store listing text, privacy policy and graphics into the repo.
- Recruiting testers: 6 now, need 12+ opted in for 14 days.

## Open items (not started)
- Round header icons with no text labels, in both Simple and Full view.
- Smoother swipe animation between verses.
- Generating the real picture cards from the pack (Nabarun, home lab).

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
