# Owner 2. Changing the app and releasing it

## From an idea to testers' phones
1. **Decide.** Every decision goes into [DECISIONS.md](../DECISIONS.md) the
   same day. A replaced entry gets a "Now:" line.
2. **Pictures first** for anything visible: 2 or 3 before/after pairs. Nothing
   is built or merged until you say OK (D27).
3. **A pull request.** One that changes the app must also change:
   - `docs/CHANGELOG.md`: one plain line under "Unreleased". All lines
     together fit Play's 500 characters (D32);
   - `docs/STATUS.md` (D49);
   - `docs/DESIGN.md` for a visible change (D34);
   - this manual: the lesson that describes what changed, in the same PR
     (D94). A decision with no code goes into its lesson or the "not built"
     page the same day.
4. **Checks run by themselves**: tests, the look of the screens against
   approved pictures (D27), the notes line, and the manual check (D94: a
   file, text, saved value or decision with no lesson fails). Docs-only
   changes run only the manual check, when they touch the manual or the
   decisions log.
5. **Review before a build**: [RELEASE-REVIEW.md](../RELEASE-REVIEW.md), with
   a walkthrough on a release build including the phone's player (D90), and
   the fresh-eyes review (D57). Run the tapping robot (D53) when much changed
   on screen.
6. **Build.** On GitHub: Actions, **Build Play bundle**, Run workflow, `main`.
   It picks the version name and code (D28), signs the bundle, files the
   notes, tags it and updates "Latest build" in STATUS.md.
7. **Upload.** Download the .aab from that run. Play Console, the test track,
   create a release, upload, paste the notes. If a code was skipped, the
   notes cover everything since the last one uploaded.
8. **Google reviews it**, then phones get it and show the update bar (D19).

The upload can also be automatic, once a secret is set up:
[PLAY-AUTO-UPLOAD.md](../PLAY-AUTO-UPLOAD.md). It was not in use when code 40
went out.

## Play Console, now and then
- The foreground service form (media playback) with a short video of Listen:
  needed because Listen plays with the app closed.
- Data safety and the hosted privacy policy must say what the app says. The
  text is `store/privacy-policy.md`.
- Production: applied for on 23 December 2026. See [STATUS.md](../STATUS.md)
  for where it stands.

## Changing the audio
1. Make the files, then run the loudness check (`tools/audio/loudness.py`).
   A file that fails is never uploaded (D38).
2. `tools/r2/upload_audio.py` on your PC: it checks every file, uploads the
   changed ones, rebuilds the packs, and sends the file list last.
3. A re-made meaning also needs its word timings made again
   (`tools/audio/word_times/`), or the lit words drift (D82).
4. Phones fetch the new file the next time that verse is played.

Details: [listen.md](../architecture/listen.md).

## Changing a text
`data/gita.json` holds everything; the format is in
[verse-data-format.md](../verse-data-format.md). Change the text, then
re-make the audio for that verse, or voice and text will differ.

## Keeping this manual right
1. `flutter test tools/guide/pictures_test.dart` takes the pictures again from
   the real app.
2. `python3 tools/guide/finish.py` adds the numbers and saves them.
3. `python3 tools/guide/check.py` fails if a screen, a text, a saved value or
   a decision has no lesson in [coverage.md](coverage.md), or a link or
   picture is broken.

The four player pictures (`player-*.jpg`) come from a test phone and are not
remade by these steps.
