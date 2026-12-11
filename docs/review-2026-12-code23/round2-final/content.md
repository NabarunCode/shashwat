# Content and translation, final check (11 Dec 2026, main at bdfdee5)

Checked: all strings added or changed in PRs 40-44 (only `aboutPicturesBody` and `pathWisdom` changed in the arbs; PR 44 added no arb keys), the lock-screen text, CHANGELOG, data. No tests run (reading only).

Key parity: 161 keys in en, hi and bn, none missing. No em or en dashes in any arb or lib string. No English left in hi/bn except product names and the language picker.

## Owner finds
| Find | Status | Where | Proof |
|---|---|---|---|
| F3 Listen claimed audio before it existed | PARTLY | "Listen · coming soon" is gone from screens (`listenSoon` key is dead). Missing-file case: `lib/audio/audio_store.dart:47` knows a 404 means "not recorded yet", but `ListenNote` has only none/lowVolume/offline/failed/partial (`listen_controller.dart:153-170`) and there is no "not recorded yet" string in any arb. A missing verse says "could not load, try later" (`audioFailed`), which is false because retrying never helps (round-1 item 8) | no test. Propose: listen test with a manifest lacking the verse expects a note "Not recorded yet" in en/hi/bn |
| F4 hi/bn silently showed English | PARTLY | Fallback is labelled (`fallbackEnglish`, `verse_text.dart:50-75`). But the Faithful chip in hi/bn (`lib/widgets/mode_switch.dart:7-12`, data has 0 hi/bn faithful) still shows Plain text plus "not ready" note on every verse | `test/data_test.dart :: translation falls back to English, then to another mode` only asserts the fallback note exists (it documents the bug). No test of the chip. Propose: per-language chip list test |
| F14 18.66 and 16.5 "do not grieve" hi/bn | FIXED | `data/gita.json` 18.66 hi "शोक मत करो", bn "শোক কোরো না"; 16.5 hi "शोक मत करो, अर्जुन", bn "শোক কোরো না, অর্জুন" (read in the data) | `test/reading_groups_test.dart :: 18.66 says do not grieve in English, Hindi and Bengali` (18.66 only; no test for 16.5: propose adding it) |
| F21 release notes missing from hand-offs | NOT FIXED for code 23 | `docs/CHANGELOG.md` Unreleased is 945 bytes; `.github/workflows/build-aab.yml:74-77` stops the build above 500 bytes, so the code 23 build will fail. Process rule exists (D32) | `changelog-check.yml` checks only non-empty and no em dash, not the 500 limit on the PR, which is why this was missed. Propose: add the length check to the PR check |

## Round-1 items (CPM 17 and CON-01..10)
| Item | Status | Where | Proof |
|---|---|---|---|
| 17 About picture copy, Bengali digits, changelog | PARTLY | About copy fixed (arb en/hi/bn `aboutPicturesBody`; it says "open image models (Apache 2.0)", names no model, and "chapter's speaker for the rest" matches D26). Bengali digits NOT fixed: `lib/widgets/reading_controls.dart:74` passes `state.textScaleLabel` ("1.25×" Western) and `lib/screens/full_home.dart:246` passes an int into `chapterWheelLabel` (generated bn text prints "5টা" in Western digits). Changelog filled but over limit (see F21) | no test |
| CON-01 Faithful chip in hi/bn | NOT FIXED | `mode_switch.dart:7-12` same four chips for every language | no test |
| CON-02 helpline tap to call | NOT FIXED | `feelings_screen.dart:139` still `SelectableText`; no url_launcher in pubspec; 14416 still unverified | no test |
| CON-03 Wisdom path name hi/bn | DECIDED-OTHERWISE, done | D45: hi "मूल सीख", bn "মূল শিক্ষা" (`app_hi.arb:84`, `app_bn.arb:84`). Used by the one shared `ReadingPathSwitch` (`read_screen.dart:331-336`), so Settings (`settings_screen.dart:48-50`), Chapters and the Simple label (`simple_home.dart:355`) all match. No clash with any chapter name in data. DESIGN.md still says "Full reading · Wisdom path" for English, fine | no test. Propose: data test that `pathWisdom` differs from every chapter name |
| CON-04 About pictures | FIXED | see item 17 | no test |
| CON-05 view/mode naming | NOT FIXED | `settingsMode` en "Reading mode", `pathFull` en "Full reading" next to "Full view"; hi `settingsMode` "पढ़ने का तरीका", bn "পড়ার ধরন"; welcome titles differ from switch labels | no test |
| CON-06 dead strings | NOT FIXED | unused keys in all three arbs: `audioSoon cardsCount cardsRecallSoon listenLoading listenSoon meaningHeading navCards navListen romanHeading sanskritHeading sourcesTitle textBigger`; `lib/screens/coming_soon.dart` unused | no test |
| CON-07 hi/bn What's new | NOT FIXED | `build-aab.yml:78-79` writes only `whatsnew-en-IN` | no test |
| CON-08 spelling | NOT FIXED | hi `hintLanguage` "हिन्दी" vs "हिंदी" elsewhere; hi `textSizeLevel` full stop; bn "ছবির কার্ড" in `aboutPicturesBody` vs "ছবি-কার্ড" | no test |
| CON-09 Western digits in bn | NOT FIXED | same as item 17 | no test |
| CON-10 dashes in 1922 text | NOT FIXED (docs only) | exception not written in DECISIONS | no test |

## New findings (ranked)
[N-01] P0, effort S. `docs/CHANGELOG.md` Unreleased (945 bytes, 10 lines, with a stray blank line in the middle). `build-aab.yml:74` fails above 500 bytes, so Release builds will stop at code 23. Fix: replace the Unreleased block with the paste-ready notes below (491 bytes) and add the length check to `changelog-check.yml`. Also fix the header "Last code uploaded: 21": the owner says 22 went up; if 22 was not uploaded, the 22 block must be merged into these notes and trimmed.

[N-02] P1, effort S. Faithful chip in hi/bn (CON-01). Every Hindi and Bengali reader taps the second chip and gets Plain plus "not ready". Fix: per-language chip list; reset a saved faithful to plain.

[N-03] P1, effort S. No "Not recorded yet" note (F3, CPM 8). A missing verse says "try again later" forever. Fix: new key `audioNotRecorded` (en "This verse has not been recorded yet.", hi "इस श्लोक की रिकॉर्डिंग अभी नहीं हुई है।", bn "এই শ্লোকের রেকর্ডিং এখনও হয়নি।") and a `ListenNote.notRecorded` for a 404 or a verse absent from the manifest.

[N-04] P1, effort S. Helpline not tappable (CON-02). Fix: "Call 14416" button, tel: link; verify the number at telemanas.mohfw.gov.in first (unverified here).

[N-05] P2, effort S. Lock-screen text. Title is localised and names the verse ("Verse 2.47", hi "श्लोक 2.47", bn with Bengali digits: `lib/main.dart:62-72`, from `verseTitle`). But `lib/audio/media_session.dart:62` album is hard-coded English "Bhagavad Gita", and the notification channel name `'Listen'` (line 32, visible in Android's notification settings) is English. The title is also fixed when the verse starts, so changing language mid-play does not update it (Listen stops on a language change per CPM 5, so low risk). Fix: album from a new key (hi "भगवद्गीता", bn "ভগবদ্গীতা"); channel name via a localised string or leave "Listen" and say so.

[N-06] P2, effort S. Western digits in bn on two labels (item 17). Fix: `context.digits(level)`; make `chapterWheelLabel` take a String.

[N-07] P2, effort M. Play What's new only in English (CON-07); hi and bn readers see English.

[N-08] P3, effort S. Dead keys, naming and spelling slips (CON-05, 06, 08). Zero risk to delete the dead keys; add the CI check that fails on an unused arb key.

## Paste-ready code 23 notes (491 bytes, no em dashes, covers everything since code 22)
```
- Listen keeps playing when you leave the app, with Pause and Stop on the lock screen.
- Verses you already have play at once, even offline.
- Download progress shows as a line along the Listen button.
- Every verse now has the same screen: big Previous, Next and Listen. Next carries on into the next chapter.
- Simpler chapter list. New readers start on the Wisdom path; Full reading is one tap away.
- Today shows the new day's verse when you reopen the app.
- Reinstalling starts fresh.
```
Dropped from Unreleased for length: "About the texts now describes the picture cards correctly" (not reader-visible news). The Play listing is English only until N-07 is done.
