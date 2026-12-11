# Networking and performance review, code 23
Read-only; flutter not run. Nothing below was measured on a device. Numbers are worst cases computed from the constants.

## Findings (ranked)

1. [NET-01] P0, effort M. `lib/audio/audio_store.dart:230-261`, `lib/audio/listen_controller.dart:235-241`, `:406`, `:439`, `lib/widgets/audio_settings.dart:39`. **The manifest fetch sits in front of every Listen tap, and after a failure it is retried on every tap.**
   Problem: `manifest()` returns the cached copy only when `_manifestFetched != null`, and `_manifestFetched` is set only by a successful network fetch (line 253). After an app start the disk copy is read only when the network fetch fails. After a failed fetch `_manifest` is set but `_manifestFetched` stays null, so the next tap fetches again. `toggle()` awaits it (line 235) before it looks at the local files. A fetch is 3 attempts. Each attempt can take 5 s to connect, or 5 s connect plus 5 s first byte, and attempts are 0.3 s and 0.6 s apart. So on weak or hanging mobile data one tap waits about 16 s to 31 s, even when the verse's audio is already on the phone. In airplane mode it still costs at least 0.9 s of retry delays per tap. A second blocking fetch is triggered at line 239-241 whenever the manifest lacks a file for the page (the 15 Bengali verses), if the last fetch is over 1 minute old or never succeeded. That can double the wait to about 60 s. Opening Settings (audio_settings.dart:39) and `warmUp` have the same wait. This is the code 21 "hidden 30 s" bug again, in a different place.
   User impact: tap Listen on a downloaded verse in a lift, metro or weak-signal spot and nothing plays for up to half a minute. The offline promise breaks exactly where it matters.
   Fix: (a) In `AudioStore`, add `manifestNow()`. It returns `_manifest`, or reads `manifest.json` from disk once and caches it, with no network. `toggle()` and `_prefetchChapters` use it. (b) `toggle()` skips the manifest wait: if every wanted path passes `has()` it plays at once. Otherwise it downloads using the cached manifest. (c) Refresh the manifest only in the background: from `warmUp`, and once after a tap when `wanted(...)` is short, never before playing. Set `_manifestFetched = DateTime.now()` also on a failed attempt, so one failure does not trigger a refetch on every tap. Retry no sooner than 60 s later. (d) Give the manifest fetcher its own limits: 1 attempt, 4 s total, via `.timeout(Duration(seconds: 4))` around `manifest()`. (e) Deadline for the first file of a tap: if no byte arrives in 8 s in total, show `ListenNote.failed` or `offline` instead of the 3-attempt chain.
   Test: a fake worker that never answers `manifest.json`; a verse already on disk must reach `ListenStatus.playing` in under 300 ms, with 0 network requests.

2. [NET-02] P1, effort S. `lib/audio/audio_store.dart:88-94`, `:70`. **One stalled request closes the shared HttpClient and kills every other download in flight.**
   Problem: all downloads share one `HttpClient` (`_client`). On a retry, `_client?.close(force: true)` aborts every request running on it: the foreground verse (3 at a time), the chapter prefetch (2), "Download all" (4) and the bed. The aborted requests get a `SocketException` or `HttpException`, which is mapped to `offline: true`, so each one burns an attempt and retries 0.3 s or 0.6 s later. Each can close the client again. A stalled background prefetch can therefore restart the verse the user is waiting for.
   User impact: Listen is slower exactly when the network is flaky; with 3 attempts used up by other requests' retries the tap ends in a false "no connection".
   Fix: give each `get()` its own client for its attempt: `HttpClient()..connectionTimeout=..` created per call and closed in `finally` (`client.close(force: true)` only for that call). Or keep a pool, and replace `_client` with a new instance without force-closing the old one (`_client?.close()` lets in-flight requests finish). The 5 s `idleTimeout` already keeps reuse cheap.
   Test: two concurrent `get()`s on the fake worker, the first request hangs once; the second must finish on its first attempt.

3. [NET-03] P1, effort S. `lib/audio/audio_store.dart:106-110`, `:122-126`. **Server errors are never retried, and the drain has no timeout.**
   Problem: any non-200 answer (500, 502, 503, 429, Cloudflare 1027 when the free daily cap is spent) becomes a non-offline `AudioFetchError` and `break`s the retry loop. Only network exceptions are retried. The comment says 403 and 404 will not change, which is true, but 5xx and 429 usually do. Line 125 `await res.drain<void>()` has no timeout and can hang after an error status. The user sees the generic "failed" note whether the cause is the server, their data or the cap.
   User impact: one Worker or R2 hiccup (an R2 read error is an uncaught Worker exception, so a 500) fails a Listen that a 0.5 s retry would have saved. When the daily cap is hit every user gets the same unexplained failure.
   Fix: retry once (after 500 ms) for status 429 and 500-599, in the same loop; no retry for 403 and 404. Add `.timeout(stallTimeout)` to the drain (or skip draining and close the client). Add a distinct `AudioFetchError.busy` and a `ListenNote.busy` line ("The audio server is busy. Try again in a little while.", plain words, no em dash, Hindi and Bengali strings too), so that cap days are explained.
   Test: fake worker answering 503 once then 200: the tap must play. 403 must fail after 1 request.

4. [NET-04] P1 (owner decision), effort M. `lib/audio/listen_controller.dart:436-460`, `cloudflare/audio-worker/src/index.js` header comment. **Chapter prefetch spends about 150 of the 100,000 daily Worker requests on every first Listen.**
   Problem: after the first sound, `_prefetchChapters` queues every missing file of the chapter, 2 per verse: chapter 2 is 144 requests, chapter 18 is 156. The Worker cap (free plan, 100,000 requests a day, D42) is shared by all users. About 650 first Listens a day in fresh chapters, or fewer when people also use Download all, use it up. After that Cloudflare answers errors for everyone (see NET-03), including the first verse of a new user. It also downloads about 10 MB per chapter on mobile data without asking; "Download all" has the Wi-Fi check (`device.unmetered()`, line 478), the prefetch does not.
   User impact: today the cap is far away. On a good day (a Play feature, or a share on WhatsApp) it is one day of failures for all users, with no way to see why.
   Fix (recommended): when `!await device.unmetered()`, prefetch only the next 10 verses (about 20 requests, about 1.4 MB) and let the whole chapter come on Wi-Fi. Add a request counter to the Worker's logs if a dashboard is wanted. This changes D31's "then the chapter in the background", so it needs Nabarun's OK and a DECISIONS.md entry.

5. [NET-05] P1, effort S. `lib/audio/listen_controller.dart:418-428`, `:431-460`, `:507-512`, `:256-272`. **Background downloads are not cancelled when the user stops, deletes, or moves on.**
   Problem: (a) `stop()` bumps `_run` but not `_prefetchGen`, so the chapter prefetch keeps going after Stop. (b) `deleteAll()` ("Delete downloaded audio") also does not bump `_prefetchGen`: the prefetch re-downloads the chapter right after the user cleared storage, and the in-flight "Download all" workers (4) write their files into the freshly deleted folder. (c) A tap on another verse leaves the old tap's 3-wide pool running to the end of its page (`pool.run(() => store.ensure(p))` never checks `run != _run`); it keeps `_foreground > 0` and competes for bandwidth with the new tap's files. (d) Nothing stops downloads when the app goes to the background.
   User impact: "Delete downloaded audio" does not stay deleted; Stop does not stop data use; a quick second tap is slower than it needs to be.
   Fix: Keep the prefetch running after Stop (it builds the offline chapter), but in `deleteAll()` always `_prefetchGen++; _cancelDownload = true;` and wait for `_inflight` to drain before `store.deleteAll()`. In `toggle()`, wrap the pool job: `() => run == _run ? store.ensure(p) : Future.error(AudioFetchError('cancelled'))`. Cancel prefetch from a `WidgetsBindingObserver` on `AppLifecycleState.paused` when not playing.
   Test: start a chapter prefetch, call `deleteAll()`, wait 2 s: file count on disk must stay 0.

6. [NET-06] P2, effort S. `lib/audio/audio_store.dart:214-221`, `:318-328`, `lib/audio/listen_controller.dart:262-270`. **A full disk or any file error is not handled, and one failed index save breaks every later save.**
   Problem: `writeAsBytes` and `rename` throw `FileSystemException`, not `AudioFetchError`. In `toggle()` the rethrow at line 268 ends in the generic catch (shows "failed", which reads as a server problem), and the `Future.wait(...).whenComplete(_endForeground)` future at line 272 becomes an unhandled async error. In `fetchMissing` the worker dies with the same exception and the unawaited prefetch errors out silently. In `_saveIndex`, `_saving = _saving.then(...)`: if one save throws, the chain stays failed, every later `ensure()` throws the old error after downloading, until the app restarts.
   User impact: on a phone with a full disk (common on cheap Android devices) Listen says "failed", wastes data re-downloading, and stays broken until restart.
   Fix: in `_ensure` catch `FileSystemException` and throw `AudioFetchError('disk full', disk: true)` (new flag) mapped to a `ListenNote.diskFull` ("Your phone is out of space. Free some space and try again."); `_saveIndex`: `.then(...).catchError((_) {})` per link so the chain recovers. In `fetchMissing` stop quietly on `disk`.
   Test: a fake store root on a read-only directory: `toggle` must end with `diskFull`, and a later `ensure` after the directory becomes writable must succeed.

7. [NET-07] P2, effort S. `lib/audio/audio_store.dart:75-80`, `cloudflare/audio-worker/src/index.js:27`, `:49`. **A phone clock more than 3 days off makes all audio fail with a generic message.**
   Problem: the signature uses the phone's `DateTime.now()`, and the Worker accepts only ±3 days (`WINDOW_S`). Outside that window every request, including the manifest, gets 403 "Expired". The app treats 403 as final and shows "failed". Phones whose clock is wrong (battery reset, manual date, a phone that was off for months) never get audio, and nothing tells them why.
   User impact: Listen never works on those phones; a support request with no clue.
   Fix: the Worker adds `date` (already added by Cloudflare) and the app, on a 403, reads `res.headers.date`, stores `skew = serverTime - clock()` in `WorkerFetcher`, and retries once with the corrected `t`. Also add a `ListenNote.clock` line ("Your phone's date and time look wrong. Set them to automatic and try again.") if the retry still gets 403. Test in `cloudflare/audio-worker/test.mjs` and a Dart test with `clock` 10 days off.

8. [NET-08] P2, effort S. `cloudflare/audio-worker/src/index.js:56-69`, `lib/audio/listen_controller.dart:406-416`, `lib/audio/audio_store.dart:230-261`. **Every app open downloads the whole manifest again, and the bed track is fetched even when it is switched off.**
   Problem: the manifest has 5 sets x 700 verses = 3,500 entries; with the `[size,"16 hex"]` format that is about 200 KB (estimate; the real file is not in the repo; the Worker does not state a compression guarantee). It is fetched on every app open by `warmUp` with no `If-None-Match`, although the Worker already sends an `etag` and `no-cache`. The Worker never answers 304. `warmUp` also downloads `bed/tanpura.opus` (234 KB, `/mnt/project-files/listen-build/bed/tanpura.opus`) without checking `settings.bedOn`, so people who never use the background sound still pay 234 KB once, on mobile data, at first open.
   User impact: about 0.2 MB per open on prepaid data in India, and extra battery on every launch; the Worker request counter also grows by 1 per open.
   Fix: Worker: `const object = await env.AUDIO.get(key, { onlyIf: request.headers });` and if `object.body === undefined` return 304 with the etag (this still counts one R2 read). App: store the etag next to `manifest.json`, send `If-None-Match`. `warmUp`: fetch the bed only when `bedOn` and on first Listen otherwise (`_startBed` already fetches it). Keep manifest refresh to once per 6 hours on warm start.

9. [NET-09] P2 (unverified, not measured), effort S. `lib/main.dart:14-18`, `lib/data/verse_library.dart:41-60`. **The 1.7 MB verse file is parsed on the UI isolate before the first frame.**
   Problem: `data/gita.json` is 1,713,531 bytes. `rootBundle.loadString` decodes large strings off the UI isolate, but `jsonDecode` and the 700 `Verse.fromJson` calls then run on it, inside `Future.wait` in `main()`, before `runApp`. On a low-end phone this is plausibly 60-150 ms of blank launch screen. `AppState.load` and `getApplicationSupportDirectory` run in parallel, which is right.
   User impact: a slow first frame on cheap phones; elders on old devices see the white or splash screen longer.
   Fix: `Isolate.run(() => VerseLibrary.parse(json))` (pass the string, return the object; `Verse` is a plain class, so it can cross the isolate boundary) or `compute`. Measure first with `flutter run --profile` and the timeline: if under 50 ms, drop this.

10. [NET-10] P2, effort M. `test/listen_timing_test.dart`. **The timing test proves only the loopback with a fake; it would not have caught NET-01, 02, 03, 05.**
   It runs the real `WorkerFetcher` and `AudioStore` (good), but against `http://127.0.0.1`: no TLS, no DNS, no mobile latency or loss, no Cloudflare, no R2, no audio decode, no real clock. Its numbers (400 ms first byte, 300 KB/s) are invented. The "dead connection" test hangs only the first request (the manifest) with a 1 s stall limit, so the 3 x 10 s production path is never run. Missing cases: a manifest that never answers while the verse is already on disk (NET-01), a 5xx (NET-03), two concurrent requests with one hanging (NET-02), `deleteAll` during a prefetch (NET-05), disk full (NET-06), a wrong clock (NET-07), the manifest etag (NET-08). Fix: add those as tests, and a once-per-release manual check on a real phone on mobile data and in airplane mode, logging the `debugLog` lines ("manifest ready at", "first sound at"). Of the owner's five code 22 findings, none falls in networking; the closest is no. 5 (audio keeps playing after leaving the app), which a lifecycle test (`AppLifecycleState.paused` stops playback) would have caught.

11. [NET-11] P3, effort S. `lib/audio/audio_store.dart:213-219`, `:250-252`. **The index is rewritten whole after every file; the manifest copy is not written atomically.**
   Problem: each downloaded file triggers `jsonEncode` of the whole index and a write of the whole `local.json` (up to 3,500 entries, about 200 KB), serialised through `_saving`. "Download all" (1,400 files) is about 1,400 writes averaging 100 KB, about 140 MB of IO on the UI isolate's file queue, on a cheap flash. `manifest.json` is written directly with `writeAsBytes`; a kill during the write leaves a truncated file, which the fallback reads as "no manifest" (null).
   Fix: debounce `_saveIndex` to once per second (timer) and once at the end of `fetchMissing`; write `manifest.json` through a `.part` and rename.

12. [NET-12] P3, effort S. `lib/widgets/picture_card.dart:86-93`, `lib/app.dart:57-60`. **Pictures decode at full size; the update banner resets on a theme change.**
   Problem: `Image.asset` has no `cacheWidth`: each 1408 x 704 card decodes to about 4 MB (1408 x 704 x 4) although it is shown about 1080 px wide at most, and nothing precaches the next verse's picture, so a swipe may show the placeholder for one frame. Assets are modest (cards 5.0 MB for 108 files, murals 5.4 MB, fonts 2.4 MB, data 1.7 MB). Separately, `KeyedSubtree(key: ValueKey(dark))` wraps `UpdateBanner`, so when the phone flips between light and dark the banner state is recreated: it asks Play again (`_check`), and a running "Downloading" bar returns to hidden. The Play calls have no timeout (they are local IPC, low risk).
   Fix: `cacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context)).round()`; `precacheImage` the next verse's card in `didChangeDependencies`. Move `UpdateBanner` outside the keyed subtree. Both visual-neutral; run the goldens (D27).

## Timing and size constants (every one in lib/ and the Worker)

| Where | Constant | Value | Verdict |
|---|---|---|---|
| audio_store.dart:53 | connectTimeout | 5 s | OK for a single attempt; too long x3 on the critical path (NET-01) |
| audio_store.dart:54 | stallTimeout (first byte and gap between chunks) | 5 s | OK on 4G/Wi-Fi; may false-trigger on 2G; keep, add an overall deadline |
| audio_store.dart:55 | attempts | 3 | Too many for the manifest and for foreground files (30 s worst case); use 2 for files, 1 for the manifest |
| audio_store.dart:72 | idleTimeout (kept-alive connection) | 5 s | OK |
| audio_store.dart:93 | retry back-off | 300 ms x i (0.3 s, 0.6 s) | OK; adds 0.9 s even offline (NET-01) |
| audio_store.dart:110 | retry only if `offline` | non-network errors never retried | Wrong for 5xx/429 (NET-03) |
| audio_store.dart:125 | drain after non-200 | no timeout | Wrong (NET-03) |
| audio_store.dart (none) | whole-request deadline | none | Missing |
| audio_store.dart:233 | manifest maxAge | null (once per open) | Wrong: refetch after failure on every tap (NET-01) |
| listen_controller.dart:163 | gap between verse files | 500 ms | OK (design) |
| listen_controller.dart:158 | lowVolume | 0.15 | OK |
| listen_controller.dart:240 | manifest re-look interval | 1 minute | Wrong place: blocks the tap (NET-01) |
| listen_controller.dart:258 | foreground download pool | 3 | OK |
| listen_controller.dart:277 | progress ticker | 150 ms | OK (2 stat calls per tick) |
| listen_controller.dart:454 | prefetch workers | 2 | OK; whole chapter, see NET-04 |
| listen_controller.dart:491 | download-all workers | 4 | OK on Wi-Fi |
| listen_controller.dart (none) | warmUp timeout | none | Missing; runs in background, harmless once NET-01 is fixed |
| audio_config.dart | audioVersion | v1 | OK; the 15 re-rendered Bengali verses keep the same path, so the checksum is the only invalidation (works, `has()` compares hashes) |
| Worker index.js:27 | WINDOW_S | 3 days either side | Too tight for wrong clocks (NET-07) |
| Worker index.js:32 | MAX_UPLOAD | 1 MB | OK (files about 70 KB) |
| Worker index.js:59-66 | cache-control | audio `private, max-age=31536000`; manifest `no-cache` | Harmless: the Dart client has no HTTP cache; Cache API on workers.dev is believed to be a no-op (unverified), so no Worker caching is proposed |
| Worker | Range, 304 | not handled | Range not needed (files under 1 MB, played from disk); 304 wanted (NET-08) |
| Worker | daily cap | 100,000 requests (free plan) | No app-side handling (NET-03, NET-04) |
| app_state.dart:260 | hintQuietStart | 10 s | OK (D41) |
| first_use_hints.dart:59 | dwell | 30 s | OK (design) |
| first_use_hints.dart:148 | showFor | 12 s | OK |
| first_use_hints.dart:158 | pulse animation | 1400 ms | OK |
| swipe_hint.dart:41 | swipe hint animation | 1900 ms | OK |
| swipe_effect.dart:5 | swipeDuration | 320 ms | OK (D25) |
| verse_screen.dart:136 | read-after timer | 8 s | OK (D23) |
| app_state.dart:179,188; full_home.dart:412 | day arithmetic | `Duration(days:)` | OK |
| update_banner.dart | Play checks | no timeout | OK (local IPC), see NET-12 |
| main.dart | startup | 3 awaited futures before runApp | See NET-09 |
| assets | sizes | cards 5.0 MB (108 files), murals 5.4 MB, fonts 2.4 MB, gita.json 1.7 MB, assets/data 32 KB | Fine for an APK; decode size matters more (NET-12) |
| tanpura bed | size | 234 KB | OK; fetched even if bed is off (NET-08) |

## Keep
- `AudioStore` writes `.part` then renames, checks size and 16-hex SHA-256 against the manifest, and shares one download between simultaneous callers (`_inflight`): no half files ever play.
- Foreground tap goes first (`waitTurn`/`_foreground`), each verse starts when its own two files arrive, files fetch 3 at a time in reading order.
- Worker is cheap and safe: one R2 read per accepted request, reject before reading, constant-time HMAC, path whitelist, no paid features (D42).
- Checksum and index cost is negligible (SHA-256 of about 70 KB, under 1 ms); no UI-thread work worth moving apart from NET-09.
- Download progress, `ListenNote` split between `offline`, `failed` and `partial` (the 15 missing Bengali verses play Sanskrit with a note).
