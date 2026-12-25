# Owner 2. Changing the app and releasing it

This page describes how an idea becomes a new version on readers' phones, and what to
do when a recording or a text has to change.

## From an idea to readers' phones
1. **Decide.** Every decision is written into [DECISIONS.md](../DECISIONS.md) on the same day.
   If it replaces an older one, the older entry gets a line that begins with "Now:".
2. **Look at pictures first.** For any change you can see, you get two or three pairs of
   pictures, before and after. Nothing is built or merged until you agree (D27).
3. **Make the change in a pull request.** This is a proposal on GitHub that can be checked
   before it becomes part of the app. A pull request that changes the app must also update:
   - `docs/CHANGELOG.md`, with one plain line under "Unreleased". All lines together must fit
     into the 500 characters that Google Play allows (D32);
   - `docs/STATUS.md`, which shows where the project stands (D49);
   - `docs/DESIGN.md`, if the change can be seen (D34);
   - this manual. The lesson that describes the feature changes in the same pull request
     (D94). A decision that needs no code goes into its lesson, or into
     [Owner 4](owner-4-not-built-and-unchecked.md), on the same day.
4. **Let the automatic checks finish.** They run the tests, compare the screens with the
   approved pictures (D27), and check the release note. A further check makes sure that every
   file, text, saved value and decision has a lesson in this manual (D94). If only documents
   changed, only the check of the manual runs, and only when the manual or the list of
   decisions was touched.
5. **Review the app before a build.** The steps are in
   [RELEASE-REVIEW.md](../RELEASE-REVIEW.md). They include a walk through the real release
   build, with the phone's player (D90), and a review by someone who has not seen the app
   being built (D57). If much has changed on the screen, also run the robot that taps every
   button (D53). When Listen has changed, run **Emulator test** with the suite `player`, and
   with `continuous` for continuous listening (D93): it plays chapter 12 to its end with the
   screen off, presses Pause, Play and Next in the notification, opens the moon's sheet and
   closes it with the phone's Back, and prints how long each Listen tap waited for its first
   sound.
6. **Build it.** On GitHub, open Actions, choose **Build Play bundle**, tap Run workflow, and
   keep `main` as the branch. GitHub chooses the version number (D28), signs the file, stores
   the release notes with it, and writes the new build into STATUS.md.
7. **Upload it.** Download the file that ends in .aab from that run. In Play Console, open the
   track (Production since the app went public on 24 December 2026; a test track if testers
   should try it first), create a release, upload the file and paste the release notes. If you skipped
   a build, the notes must cover everything since the last one you uploaded.
8. **Wait for Google.** Google reviews the release. After that phones receive it, and the app
   shows the bar for a new version (D19).

The upload can also happen automatically once a secret key is set up.
[PLAY-AUTO-UPLOAD.md](../PLAY-AUTO-UPLOAD.md) explains how. It was not in use when code 40 was
released.

## What Play Console needs from time to time
- **The form for the foreground service**, with a short video of Listen. Google asks for it
  because Listen continues to play when the app is closed.
- **The data safety form and the privacy policy on the web.** Both must say the same as the app.
  The text is in `store/privacy-policy.md`.
- **Access to production**, which means a public release: applied for on 23 December 2026,
  granted, and the app has been public since 24 December 2026 (code 45).

## When a recording changes
1. Make the new file and run the check for loudness, `tools/audio/loudness.py`. A file that fails
   is never uploaded (D38).
2. If you made a new recording of a meaning, measure its words again with the tools in
   `tools/audio/word_times/`. Otherwise the highlighted word no longer matches the voice (D82).
   For a Bengali meaning, `tools/audio/bengali/full.py` makes, checks and times it in one go, and
   `add_takes.py` puts the new timings beside the old ones, so words light up with both files (D108).
3. Give the new recordings a new list. Raise the number of `audioList` in
   `lib/audio/audio_config.dart`, for example to `manifest-3.json`.
4. Run `tools/r2/new_takes.py` on your PC. It puts the new files beside the old ones, sends the new
   list last, and reads everything back. The recordings of older app versions stay untouched (D112).
5. Release the app. You never have to know who has updated. People on an older version keep hearing
   the old recordings, and the new version replaces the saved ones by itself (D107).

You will find the details in [listen.md](../architecture/listen.md).

## When a text changes
All texts are in the file `data/gita.json`, and [verse-data-format.md](../verse-data-format.md)
explains how it is built. After you change the Plain meaning or the Sanskrit of a verse, its
recording has to be made again too. Otherwise the voice says something else than the screen.

## New pictures for the Play Store page
The Store page shows eight screenshots. Make them again when the look of the app changes.
1. `flutter test tools/store/screens_test.dart` takes the eight screens from the real app.
2. `NODE_PATH=$(npm root -g) node tools/store/compose.js` adds the phone frame and the caption, and
   saves the finished pictures in `build/store/`, in the size Google Play asks for. The first
   command also saves the tablet pictures in `build/store/raw/tablet7/` and `tablet10/`. They go
   on Play without a frame or caption, because Google asks for no added text on tablet pictures.
3. In Play Console, open Grow users > Store presence > Main store listing (the path in Google's
   help page), and replace the phone screenshots under Graphics.
4. On the Review step, label the new pictures as made with AI, because the verse pictures are. Then
   save, and send the change from Publishing overview.

The text of the page is kept in [listing.md](../../store/listing.md). Change it there too.

## Keeping this manual up to date
1. `flutter test tools/guide/pictures_test.dart` takes the pictures again from the real app.
2. `python3 tools/guide/finish.py` adds the numbers to the pictures and saves them.
3. `python3 tools/guide/check.py` reports anything that is missing: a screen, a text, a saved value
   or a decision without a lesson in [coverage.md](coverage.md), and any broken link or picture.

The pictures of the phone's player (`player-*.jpg`) come from a test phone. These steps do not make
them again.

**How the manual is written.** Use full, unhurried sentences that say who does what, when it
happens and what the reader sees. Explain a word that belongs to the app the first time it
appears. The text in a table must make sense when it is read alone.
