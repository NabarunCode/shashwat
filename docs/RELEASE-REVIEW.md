# Release review checklist (before every Play build)

Run by the department heads (nabarun-review-board) on main before a build is
handed over. State only what was checked; mark the rest "not verified".
Nabarun must never be the one who finds these.

## Every release
1. Whole test suite, analyzer, design lock and goldens green.
2. Real interaction, not only screenshots: Next, Previous, swipe, Today,
   Back, Listen on every verse screen, in Simple and Full, en/hi/bn,
   light/dark, normal phone and small phone with big text. Any layout error
   or step that does not move is a blocker.
3. Simple vs Full parity for each action: same result, same feel, same cost
   (test/simple_full_parity_test.dart, test/listen_follows_verse_test.dart).
4. Listen: starts, stops when the verse changes, background play with Pause
   and Stop in the notification, Resume after a call; the notification icon
   is kept in release builds (res/raw/keep.xml). Run the emulator test
   (at least suite "player") and read its "PLAYER" lines: any FAIL stops the
   release (D90).
5. **Everything follows the chosen language.** Every translation mode chip,
   label, note and audio must be in the language the reader picked. Anything
   that cannot be (1922 = Annie Besant's English, a mode not yet written in
   Hindi or Bengali) is hidden in that language or clearly labelled, never
   shown silently in English or as a copy of another mode. Added 11 Dec 2026
   after Nabarun found "1922" showing English in Bengali.
6. Every screen keeps its view's way around: Full view's bar, Simple's
   Chapters row, Back to where the reader came from
   (test/screen_map_test.dart, D52). Added after Nabarun found "Continue"
   opening a page with no Full view bar.
7. Each of Nabarun's past finds re-checked with the test that proves it
   (docs/review-2026-12-code23/round2-final/OWNER_FINDS.md).
8. Release notes under "Unreleased" fit Play's 500 characters and start
   after the last code uploaded.
9. View diff and purpose checks green (`test/view_diff_test.dart`,
   `test/control_purpose_test.dart`, D57); `tools/review/replay_finds.sh`
   still catches every past find it caught before.
10. Fresh-eyes review (`docs/review-fresh-eyes.md`): a reviewer with no
    build context, given only Nabarun's rules and side-by-side screenshots,
    answers "what would Nabarun complain about?". Its finds are fixed or
    put to him before the build.
