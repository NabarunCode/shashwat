# UI/UX, final check (11 Dec 2026)
Read code on main (bdfdee5), viewed goldens, ran `test/one_verse_screen_test.dart` (7 passed). No other test run.

## Owner finds
| Find | Status | Where | Proof |
|---|---|---|---|
| F1 Simple heading two fixed lines | FIXED (carried over, unchanged) | VerseHeading, `lib/screens/simple_home.dart` | design_lock/goldens (not re-read this round) |
| F9 text size shared + shown on A+ | FIXED | `TextSizeButton` in `lib/widgets/reading_controls.dart`, used by both views and verse page | `test/one_verse_screen_test.dart` (TextSizeButton on every entry point); no test that the value is shared when switching view: propose one |
| F12 button shapes, clipped bn labels, wrap | PARTLY | shared `BigButton`/header buttons; Listen uses FittedBox | goldens bn/hi at tiny/small; no test for "Previous never wraps in bn at 1.75x" (propose) |
| F13 header 56 dp locked | PARTLY | `reading_controls.dart:17` `headerButtonSide = 56` | `test/design_lock_test.dart` "Header buttons are 56 px circles" runs on Simple and Full HOME only (all langs/phones/steps). For the Full VERSE page only `verse screen text size button` (width >= 56, one phone, en). Language and Settings buttons, roundness and equality on the verse page are not tested, nor on Favourites/Feelings/passage entries. Fix: call `_expectHeaderButtons` after opening the verse page, 3 langs x 2 phones |
| F17 progress shown | FIXED in code, ONE-STATE golden | `listen_button.dart:60-93` line along bottom, `value: loadProgress ?? 0` | `test/listen_goldens_test.dart :: listen-loading-bn-light-normal` (Simple only, light only) |
| F19 stray "Tt" on third screen | FIXED for verse page | no `Icons.format_size`; `Icons.text_fields` gone from verse page | `one_verse_screen_test.dart :: every Full entry point en/hi/bn` (7 entry points); `ux_review_test.dart:172`. Still `Icons.text_fields` on Full Today "Simple view" pill (`full_home.dart:202`) and Welcome card (`welcome_screen.dart:52`): not tested, same glyph (UX-12 open) |
| F22 one verse screen | FIXED (same frame, DECIDED not pixel-identical) | `verse_screen.dart:169-260` | `one_verse_screen_test.dart`. Golden `verse-en-light-normal.png` vs `simple-en-light-normal.png` (both viewed): same header buttons, same heading row + star, same picture, same Previous/Next/Listen. Differences: Full has a Back arrow and list/chapter name in the bar, the translation-mode strip and no Today link, "Read the full passage" or Chapters/Full view row. Matches D46 text |
| F24 ring and text same colour, spacing | PARTLY / DECIDED-OTHERWISE | ring removed (D47 pick B); label, icon and border are still all Palette.teal, a 4 dp teal line sits under the label (`listen_button.dart:36,61,86-88`). Line is spatially separate, so readable (golden confirms) | `listen-loading-bn-light-normal` light only. No DARK loading golden, no Full-view Listen golden, no paused/error/not-recorded golden. Playing is shown only in en dark Simple (`listen-playing-en-dark-normal`), solid teal with dark label: readable. Light-mode playing and dark loading never viewed by anyone. Fix: parametrise the loop over light/dark and Simple/Full |

## Round-1 items
| Item | Status | Where | Proof |
|---|---|---|---|
| 9 / UX-01 ring vs label | PARTLY (see F24); empty line at 0% still shows "0%" for the manifest wait, `loadProgress ?? 0` | listen_button.dart:60,86 | one golden |
| 11 / UX-05 one verse screen + parity test | FIXED for controls; UX-05 open: second header line differs by entry (title only from lists, chapter name from Today/Continue), and range ends still silently grey Previous/Next (18.78, 1.1, 3rd Feelings verse) | verse_screen.dart:185-190, 252-262 | `one_verse_screen_test.dart` asserts controls only, not header text or end-of-range |
| UX-02 Listen goldens with fake controller | PARTLY | two goldens only; harness default `ShashwatApp` has no `listen:` | `listen_goldens_test.dart` |
| UX-03 delete confirm, download result | NOT FIXED (parked) | `audio_settings.dart` no dialog; no cancel | no test |
| UX-04 sample library silent | not re-checked (data/state owner) | | |
| UX-06 teal on non-tappable | NOT FIXED (parked) | chips/group note | no test |
| UX-07/08 hint overlap, banner offset | NOT FIXED (parked) | first_use_hints.dart | no test |
| UX-09 snackbar over Simple Listen; missing audio message | NOT FIXED: Simple has no `bottomNavigationBar`; `ListenNote` has no notRecorded (listen_controller.dart:153) so absent files say "try later" | | no test |
| UX-10 bed switch hidden offline | NOT FIXED (parked) | | no test |
| UX-11 tap-to-call 14416 | NOT FIXED: no `tel:` in feelings_screen.dart (owner choice 5 pending) | | no test |
| UX-12 text_fields icon | NOT FIXED | full_home.dart:202, welcome_screen.dart:52 | test checks verse pages only |

## Docs check
DESIGN.md has D45 (lines 135, 251-259), D46 (153, 266-281) and the D47 progress line + background notification (168, 356). DECISIONS.md has D44-D47 (690-755). Verse header 56 dp lock for the new page: see F13, only partly enforced.

## Listen states, both views
Idle: designed (outlined teal). Loading: line + "Getting audio NN%". Playing: solid teal + Stop. Paused: looks like idle by design (D47). Error / offline / partial / low volume: snackbar only, no button state. Not recorded yet: NO designed state. Full verse and Simple share one widget so look is the same, but goldens show Simple only.

## New findings
1. [UI-N1] P1, S. `test/listen_goldens_test.dart:38-41`. Only loading-bn-light and playing-en-dark exist; owner asked "light AND dark" and never saw loading in dark or playing in light, nor Full view. Fix: 2x2 loop plus a Full verse-page golden. Needs his OK for new pictures.
2. [UI-N2] P1, S. `design_lock_test.dart:302-312`. The 56 dp lock is not enforced on the Full verse page's Language and Settings buttons or roundness; a repeat of F13 could land there unseen. Fix: reuse `_expectHeaderButtons`.
3. [UI-N3] P1, S. `simple_home.dart` (no bottomNavigationBar) and `listen_button.dart:_tap` snackbar. Error notes cover the Listen button in Simple. Fix per UX-09.
4. [UI-N4] P2, S. `listen_button.dart:86`: at 0% the line is empty and label says 0%; looks hung during manifest/first byte. Fix: indeterminate line until bytes arrive.
5. [UI-N5] P2, S. Full verse page lacks "end of range" words (UX-05); Next/Previous grey with no reason.
6. [UI-N6] P2, S. `Icons.text_fields` on two labelled pills equals the removed Tt glyph; swap and extend test.
7. [UI-N7] P2, M. Missing-recording state (15 bn verses) says "try later"; add notRecorded note and golden.
8. [UI-N8] P3, S. Destructive "Delete downloaded audio" has no confirm (UX-03).

Memory-derived facts: none used.
