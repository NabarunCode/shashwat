# Audio and media review, code 23

Read in full: audio_config, listen_controller, audio_store, device_checks, listen_button, audio_settings, MainActivity.kt,
audio-worker/index.js, upload_audio.py, Listen parts of verse_screen/simple_home/full_home, D31, D33, D38-D43. Nothing run
(read-only). Line numbers are origin/main.

## Findings (ranked)

1. [AUD-01] P0, effort M. `lib/audio/audio_store.dart:230-268`, `:53-55`, `:88-113`; `lib/audio/listen_controller.dart:235-243`.
   The next hidden hold-up, same family as the 30 s one. Every Listen tap first does `await store.manifest()`, and
   `manifest()` only returns the cached copy when `_manifestFetched != null`. That field is set only after a successful
   network fetch. So when the server is slow or unreachable, the on-disk manifest is loaded but `_manifestFetched` stays
   null, and EVERY tap re-runs the network fetch with 3 attempts x (5 s connect + 5 s first byte) + 0.9 s backoff, about
   16 s before the tap does anything (the ring sits at 0%). First-ever use with no manifest is worse: manifest 16 s, then each
   file up to about 31 s (3 attempts x 10 s) before "offline" shows. Even on good signal, the first tap after opening the app
   waits for a full manifest download (about 5 x 700 entries, roughly 200 KB, unverified) before the verse file is even
   requested. Nothing is cancelled by Stop.
   Fix: stale-while-revalidate. `manifest()` returns the in-memory or on-disk copy at once and refreshes in the background
   (set `_manifestFetched` when the disk copy loads, or track `_loadedFromDisk` separately). Block a tap on the network
   only when there is no copy at all, and then with one 4 s attempt. Give `get()` an overall deadline (8 s per file, not
   3 x 10 s) and make `offline` failures skip retries when the OS says there is no network (SocketException "unreachable").
   Add a test: cached manifest + dead network, first sound within 1.5 s.

2. [AUD-02] P0, effort S. `lib/audio/listen_controller.dart` (no lifecycle code anywhere: grep finds no
   WidgetsBindingObserver, AppLifecycleState, audio_session in lib/). `lib/main.dart:28`.
   Audio keeps playing after the app is left, the screen locks, or the app is swiped away to Recents. There is no
   foreground service or media notification (AndroidManifest has none), so this is not an intended feature: the person
   cannot see or stop it, Android 12+ may freeze the process mid-verse, and the controller still says "playing" on return.
   D31/D42 never promise background play ("a new page stops it").
   Fix: make ListenController a `WidgetsBindingObserver` (register in the constructor, remove in dispose); on
   `AppLifecycleState.paused` (and `detached`) call `stop()` (stops voice and bed). Leave `inactive` alone (permission
   dialogs, notification shade). If lock-screen listening is wanted later, that needs audio_service plus a foreground
   service: a separate, larger decision. Test: fake backend, send paused, expect stop and bed stop.

3. [AUD-03] P1, effort S. `lib/audio/listen_controller.dart:215-250`, `lib/audio/audio_store.dart:245-268`.
   Anything that throws between `_foreground++` (line 222) and the try at 285 leaves Listen "Getting audio 0%" for good and
   freezes all background and "Download all" downloads. `_fetchManifest` only catches AudioFetchError and FormatException:
   a full disk on `_manifestFile.writeAsBytes`, a missing-permission FileSystemException, or a manifest with a wrong shape
   (the `as` casts in `AudioManifest.fromJson` throw TypeError, not FormatException) escapes `manifest()`. `toggle` is
   called un-awaited from the button, so the error is silent, `_status` stays loading, and `_foreground` never returns to
   0, so `_waitTurn()` blocks every prefetch and Download all (progress stuck at 0%, button disabled) until the app is killed.
   Fix: wrap the whole body of `toggle` (from line 216) in try/catch/finally; on any error `_endForeground()`, `_reset()`,
   note `failed`. In `_fetchManifest` catch `Object` around parse and write (a failed disk write must not lose a good
   in-memory manifest) and treat TypeError as "bad manifest, keep the old one".

4. [AUD-04] P1, effort M. `lib/audio/listen_controller.dart:51-76`, `:329`.
   Playback can end up stuck on "Stop" with silence, forever. `play()` finishes only when ExoPlayer reports `completed`.
   Nothing listens for `playbackEventStream` errors, and `_voice.play()` is un-awaited (an error is an unhandled async
   error, `done` never completes). A corrupt or undecodable cached file (the index is trusted, no re-check after the rename),
   headphones unplugged (just_audio pauses on "becoming noisy"), a phone call, or another app taking focus all leave the
   player paused while the controller shows playing; `state.listening` stays true so first-use hints are suppressed too.
   There is no pause or resume, so the only recovery is Stop then Listen from the start of the verse. The app also never
   configures the audio session: default is the music profile, volume keys outside playback change ringer volume (no
   `volumeControlStream`), and spoken-word content is not marked as speech.
   Fix: (a) subscribe `_voice.playbackEventStream.listen(null, onError: (e, _) => done.completeError(e))` and
   `try { await _voice.play() } catch` inside the Completer flow; (b) listen to `_voice.playingStream`: if it turns false
   while processing is `ready` for more than 3 s without our own stop, call controller `stop()` (clean idle state, button back
   to "Listen"); (c) `AudioSession.instance.then((s) => s.configure(const AudioSessionConfiguration.speech()))` in main;
   (d) `override fun onCreate` in MainActivity.kt: `volumeControlStream = AudioManager.STREAM_MUSIC`; (e) on a decode error
   delete the file and its index entry so the next tap re-downloads.

5. [AUD-05] P1, effort S. `lib/audio/audio_store.dart:88-94`, `:69-72`, `:120`.
   One shared `HttpClient`; on every retry `_client?.close(force: true)` kills the connections of all other downloads in
   flight (pool of 3 foreground + 2 prefetch workers + Download all 4 workers). Those throw SocketException/HttpException,
   which `_once` maps to `offline: true`, so they retry too and close the client again: one dead connection can cascade
   into a retry storm, slower first sound, and `fetchMissing` treats the resulting offline error as "network gone" and
   stops the whole chapter download (line 353) although the network is fine.
   Fix: do not force-close the shared client. Give each attempt after the first its own throwaway `HttpClient`
   (create, use, `close()` in finally); or key the client per request and keep pooling only for the happy path. In
   `fetchMissing`, stop only after 3 consecutive offline errors, not the first.

6. [AUD-06] P1, effort S. `lib/audio/listen_controller.dart:507-512`, `:455-460`; `lib/audio/audio_store.dart:375-379`, `:306-328`.
   "Delete downloaded audio" does not stop the background chapter download: `stop()` does not bump `_prefetchGen`, and
   deleteAll only sets `_cancelDownload`. The prefetch workers keep running and re-create the directory, so the phone
   refills with the chapter right after the confirmation "Downloaded audio deleted" and the space used reappears. A write
   racing the delete throws FileSystemException (not AudioFetchError): uncaught in `fetchMissing`, so an unhandled async
   error from the un-awaited `_prefetchChapters`. `deleteAll` also keeps `_manifest` and `_inflight` and does not wait for
   in-flight `ensure` calls.
   Fix: in `deleteAll` do `_prefetchGen++; _cancelDownload = true;`, await the in-flight set (`Future.wait(_inflight.values)`
   with errors ignored) before deleting; in `fetchMissing` catch Object per file and count it as failed; stop prefetch
   after delete until the next Listen.

7. [AUD-07] P1, effort S. `lib/audio/listen_controller.dart:370-384`, `:93-103`; `lib/widgets/audio_settings.dart:88`.
   Background tanpura leaks and ignores settings while a verse plays:
   (a) Stop while `startBed` is inside `setFilePath` (first tap, bed download or file load takes a moment): `stop()` calls
   `stopBed()` before the bed has started, then `bed.play()` fires afterwards, and the drone loops forever with no voice and
   no button state. The guard (`run != _run`) is checked before `backend.startBed`, not after.
   (b) Switching the "Soft background sound" off while Listen plays does not stop it; switching on does not start it.
   (c) Changing the app language while Listen plays keeps playing the old language, and the highlight and Stop button now
   belong to a page in another language.
   (d) The bed ends with a hard cut at the end of the last verse (`stopBed` at line 340, no fade).
   Fix: make `JustAudioBackend.startBed` check a `_bedGen` counter bumped by `stopBed`/`stop` after `setFilePath` and
   before `play()`; in `AudioSettings` bed switch call `listen.stop()` (simplest, matches the Sanskrit-voice switch) or
   `setBedOn`; stop Listen from the language setter. Optional 400 ms volume fade in `stopBed`.

8. [AUD-08] P2, effort S. `lib/audio/listen_controller.dart:318`, `:434-461`, `:406-416`; `lib/main.dart:41`.
   Data and request-cap exposure. (a) The first Listen starts a background download of the rest of the chapter on ANY
   network, including metered mobile data (2 to 8 MB a chapter, D31 design). `device.unmetered()` exists but is used
   only for Download all. (b) `warmUp()` runs on every app open for everyone, including people who never tap Listen:
   it fetches the full manifest (about 200 KB, unverified) and the tanpura file over mobile data and costs one Worker
   request (two with the bed) per open, which is also the audio the app promises not to need ("works offline").
   (c) Each full chapter is 150 requests; the free Worker cap (100,000 a day, D42) is reached by about 650 first-time
   chapter downloads a day, and past it every user gets "Audio could not load" until midnight UTC.
   Fix: prefetch the next 10 verses only on metered networks and the full chapter only when `unmetered()` is true; call
   `warmUp()` lazily on the first Listen tap or when unmetered; send `If-None-Match` for the manifest (still one request,
   but a 304 body costs nothing) and store the ETag. Log the daily request count assumption in D42.

9. [AUD-09] P2, effort S. `lib/audio/audio_store.dart:201-221`, `:325-327`.
   Two index bugs. (a) `_loadIndex` is not memoised: concurrent first callers (3 pool workers plus warm-up) each read and
   assign a different map, entries written into the losing map are dropped, files exist on disk but are not in the index
   and are downloaded again (and the "Space used" figure is out of step with what plays offline). (b) `_saveIndex` chains
   on `_saving`; one failed write (disk full) leaves `_saving` as a failed future for the rest of the session, so every
   later `ensure()` throws FileSystemException after downloading, and Listen shows "failed" until restart. Also the full
   index (up to 3,500 entries) is re-serialised after every single file.
   Fix: `Future<Map>? _indexLoading` memoise; `_saving = _saving.catchError((_) {}).then(...)`; debounce the save (one write
   per 2 s or per 20 files, and at the end of fetchMissing).

10. [AUD-10] P2, effort S. `lib/audio/listen_controller.dart:237-242`, `:319-323`, `:283-299`.
    The 15 missing Bengali verses (1.5 2.23 6.5 6.6 9.15 9.25 10.28 10.36 11.21 11.22 13.18 17.10 17.13 17.22 18.66):
    the app does not crash and skips the meaning, but (a) on each such tap, if the manifest is older than one minute,
    the tap awaits a manifest refresh over the network BEFORE playing (`wanted().length < group.length*2` is always true
    for these verses), adding a full round trip and, offline, the AUD-01 16 s wait; (b) the person hears only the Sanskrit,
    then silence, with a 4 s snackbar ("Part of this verse's audio isn't ready yet") that the low-volume note can replace;
    in Simple view an elder sees "Stop" end for no reason. 18.66 is the most-opened verse after 2.47.
    Fix: do the refresh in the background (`unawaited`) when some files are missing, never before play; keep a
    persistent one-line "Meaning audio coming soon" under the Listen button for that page (use the existing `partial`
    state and show the text in the page, not a snackbar); add 1.5 and 18.66 hi/en fallback only if the owner chooses
    (not recommended: wrong language). Re-run the uploader when the 15 files are done; the manifest then fixes itself.

11. [AUD-11] P2, effort S. `lib/audio/listen_controller.dart:211-215`; `lib/widgets/listen_button.dart:42`.
    A second tap while "Getting audio NN%" shows cancels the load (isActive is true while loading), and the label does not
    say Stop. Elders double-tap: tap 1 starts, tap 2 within a second stops, nothing plays, no message. Same for a nervous
    re-tap on a slow network.
    Fix: ignore taps while `loading` for the first 1.5 s, or give the loading label "Getting audio 40%  (tap to cancel)"
    and make the cancel a deliberate target; ignore taps within 600 ms of the previous one.

12. [AUD-12] P3, effort S. `tools/r2/upload_audio.py:198-199, 206-222`; `lib/audio/listen_controller.dart:329`.
    (a) The uploaded manifest is built only from the local folder. Running the uploader on a folder that holds only the
    re-rendered Bengali files publishes a manifest that lists ONLY those files, and the app then treats every other verse,
    language and the bed as "not on the server": the whole Listen feature goes quiet with a "failed" note, with no error
    from the script. The Worker and app are right; the script is the foot-gun. (b) The script checks Ogg magic and size, not
    D38 loudness or duration. (c) Per-verse playback (`backend.play` per verse) rebuilds the player each verse: the gap
    between grouped verses is 0.5 s plus load time (about 0.7 to 1 s), not the promised half second.
    Fix: (a) start from the live manifest (GET it, or require manifest.previous.json) and refuse if any previously listed path
    is missing locally unless `--prune`; print "N files removed from manifest"; (b) run tools/audio/loudness.py in the
    script, abort on a verse outside -16 LUFS +/- 1; (c) preload the next verse's source with `setAudioSources` into one
    playlist where files are ready.

## Code-22 finds in my area (which check would have caught it)
1. Three verse screens: not mine (UI/UX).
2. No Previous/Next on Full Today: not mine.
3. Ring and text in one colour, no spacing: mine in `listen_button.dart:46-62` (ring and label both Palette.teal, default icon gap). No golden ever shows the loading state (goldens run with `listen == null`, so the button is never loading); a golden of the loading and playing states in Simple and Full would have caught it.
4. Settings survive reinstall: not mine (platform; `allowBackup` is not set in the manifest).
5. Audio keeps playing after leaving the app: mine, AUD-02. A lifecycle test (send paused to the controller, expect backend.stop) or a lifecycle walkthrough "background, lock, Recents, phone call, headphones" in the test matrix would have caught it; the 560-line listen tests cover taps and timing only, never interruptions or backgrounding.

## Keep
- Download path: size + SHA-256 check, `.part` then rename, per-chapter layout (`audio_store.dart:306-328`), and the shared `_inflight` map so a tap and the prefetch never fetch one file twice.
- Foreground-first ordering (pool of 3 in reading order, prefetch waits via `_waitTurn`, tapped verse plays as soon as its two files exist).
- Worker design: strict path regex, constant-time HMAC check, one R2 read per accepted request, cheap rejects, 1 MB upload cap; uploader skips unchanged files and writes the manifest last.
- Missing-file handling by manifest filter (no 404 round trips) and the partial note; stop on page change, voice change and Full verse screen dispose.
- Timing logs via `debugLog` (assert-only, nothing shipped) and the 5 s stall limits with retry on a fresh connection.
