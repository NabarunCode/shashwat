# Networking and performance, final check
Read at origin/main bdfdee5 (after PRs 40-44). One test run (`listen_timing_test.dart`, "dead network"): passed, "saved verse, dead network: 11 ms". Worst-case numbers below are computed from the constants, not measured on a phone.

## Owner finds
| Find | Status | Where (file:line) | Proof (test file :: name, or "no test") |
|---|---|---|---|
| F15 Listen took 20-60 s (hidden 30 s timeout, prefetch never cancelled, group waited for every file) | PARTLY. Hidden per-tap waits are gone: 25 s deadline per file, verse plays when its own two files are in, new tap pauses the prefetch. Still open: the very first Listen with no manifest copy can wait ~31 s before any file starts (N1); Stop does not cancel the prefetch (N2) | `listen_controller.dart:298` (fileDeadline 25 s), `:359-380` (pool of 3, per-file timeout), `:519-523` (`_waitTurn`), `audio_store.dart:62-66`, `:100-125` (3 attempts) | Partly: `listen_timing_test.dart :: first Listen, <lang>, <voice>: ...` (first sound under 2.5 s, loopback), `:: a second tap goes ahead of the chapter download`. The 25 s deadline: no test. Proposed test below |
| F27 Every Listen tap waited on a network manifest fetch | FIXED for every tap after the first successful open. Disk copy returned at once, server asked in the background, a failed try counts as tried, re-ask bounded to 4 s. NOT fixed for first-ever use (no disk copy: `store.manifest()` awaits the network with no timeout) | `audio_store.dart:262-285` (`manifest()`: `_manifest ??= await _diskManifest()`, unawaited fetch when a copy exists, `_manifestTried` set at fetch start), `listen_controller.dart:333-344` | `listen_timing_test.dart :: a verse on the phone plays at once with a dead network` (I ran it: 11 ms, every request hangs, production `WorkerFetcher` defaults 5 s / 5 s / 3). Not covered: the 4 s refresh, first use with a dead network |

## Round-1 items (CPM_DECISIONS 1, 4, 6, 8 and my NET items)
| Item | Status | Where | Proof |
|---|---|---|---|
| 1 NET-01 manifest in front of the tap | FIXED except first-ever use (above) and no 4 s limit on that path | as F27 | `a verse on the phone plays at once with a dead network` (production constants). 4 s refresh and 25 s deadline: no test |
| 4 NET-02 retry force-closes the shared client | FIXED: retry now `_client?.close()` (not forced), new client for later attempts, in-flight ones finish | `audio_store.dart:96-101` | no test of two concurrent gets with one hanging. Propose it. `a dead connection is dropped and retried` covers only a single hang with a 1 s stall (shortened constant) |
| 6 NET-05 Delete does not stop the prefetch | PARTLY. `deleteAll()` bumps `_prefetchGen` and sets `_cancelDownload`, but does not wait for the 2 prefetch plus 4 download-all requests already in flight; they finish, `_ensure` recreates the folder and writes into it right after `store.deleteAll()`. Also `_prefetchChapters` increments `_prefetchGen` only after `await store.manifest()` (line 564-565), so a prefetch still in that await escapes the cancel | `listen_controller.dart:632-638`, `:564-565`, `audio_store.dart:325-345` | no test (grep: no test calls `deleteAll`). Propose: start prefetch, `deleteAll()`, wait 2 s, file count 0 |
| 8 NET-03 5xx/429 retried, "busy" note, "not recorded" note | PARTLY. 5xx/429 now `retry:true` and retried in the same loop (`audio_store.dart:116-122`, `:140-145`); 403/404 are not. No `ListenNote.busy` exists (all server faults say "failed"). `res.drain()` after a non-200 still has no timeout (`:139`). Files absent from the manifest give `ListenNote.partial` | as shown | no test of a 503-then-200 or of a 403 failing after one request |
| NET-04 prefetch on mobile data (~150 Worker requests per first Listen) | NOT FIXED, still an owner choice. `_prefetchChapters` has no `device.unmetered()` check (only Download all has it, line 603) | `listen_controller.dart:559-585` | no test |
| NET-06 disk full | NOT FIXED (parked). `writeAsBytes` errors surface as generic "failed"; `_saveIndex` chain stays broken after one failure (`audio_store.dart:228-233`) | | no test |
| NET-07 wrong phone clock (403 Expired) | NOT FIXED (parked) | `audio_store.dart:78-82` | no test |
| NET-08 manifest ETag; bed fetched when off | NOT FIXED (parked). Worker still never answers 304 (`index.js:65` sets etag only). `warmUp` still downloads the 234 KB bed without checking `bedOn` | `listen_controller.dart:526-536` | no test |
| NET-09 JSON parse before first frame | NOT FIXED (parked, unmeasured) | `main.dart` | no test |
| NET-10 timing test too kind | PARTLY. Loopback only, but case (a) now uses production constants. Gaps listed in the last section | `listen_timing_test.dart` | |
| NET-11 whole index rewritten per file | NOT FIXED (parked) | `audio_store.dart:228` | |
| NET-12 picture decode size, banner reset | NOT CHECKED in this pass (outside the Listen path); no change seen in `lib/audio` diff | | |

## Every timing, retry and cap constant in lib/ (now)
| Where | Constant | Value | Verdict |
|---|---|---|---|
| `audio_store.dart:64` | connectTimeout | 5 s | OK per attempt. Three attempts make 15 s of connect alone |
| `audio_store.dart:65` | stallTimeout (first byte, and gap between chunks) | 5 s | OK. A server that trickles one byte every 4 s never trips it; only the 25 s file deadline stops that |
| `audio_store.dart:66` | attempts | 3 | OK for background files. Too many for the manifest on first use (N1) |
| `audio_store.dart:83` | idleTimeout | 5 s | OK |
| `audio_store.dart:105` | retry back-off | 300 ms x i (0.3 s, then 0.6 s) | OK; 0.9 s extra even when airplane mode fails instantly |
| `audio_store.dart:122` | retry rule | retry on network error and on 5xx/429, never on 403/404 | OK |
| `audio_store.dart:139` | `res.drain()` after non-200 | no timeout | Gap (P3) |
| per-attempt total | none | connect 5 + first byte 5 (+5 per stall in the body) | Whole chain max 3 x 10 + 0.9 = 30.9 s before body stalls |
| `listen_controller.dart:298` | fileDeadline | 25 s | OK as a ceiling. Clock starts when the file is queued, not when it starts (N4); the underlying download is not cancelled |
| `listen_controller.dart:338-343` | manifest re-ask condition and bound | 1 minute since last try; 4 s `.timeout` | OK. Only on a page missing a file. Uses last try, not last success (N7) |
| `listen_controller.dart:359` | foreground pool | 3 | OK |
| `listen_controller.dart:382` | progress ticker | 150 ms | OK |
| `listen_controller.dart:582` | prefetch workers | 2 | OK, but whole chapter on mobile data (NET-04) |
| `listen_controller.dart:616` | Download all workers | 4 | OK, Wi-Fi only (line 603) |
| `listen_controller.dart:198` | gap between verse files | 500 ms | OK (design) |
| `listen_controller.dart` lowVolume | 0.15 | OK |
| `audio_store.dart` manifest `maxAge` | param exists, nobody passes it | by design; once per open | OK |
| `warmUp` (`listen_controller.dart:526`) | no timeout | background, harmless |
| Worker `WINDOW_S` | 3 days either side | too tight for a wrong clock (NET-07) |
| `app_state.dart:284` hintQuietStart | 10 s | OK (D41) |
| `verse_screen.dart:143` read timer | 8 s | OK (D23) |
| `app_state.dart:203,212`, `full_home.dart:422` | `Duration(days:)` | OK |
| `first_use_hints`, `swipe_hint`, `swipe_effect` animations | 30 s, 12 s, 1.4 s, 1.9 s, 320 ms | OK (D25, D30, D41); not network |
| `media_session.dart` | no timers; `androidStopForegroundOnPause: true` | OK |
| `update_banner.dart` | no timeout on Play calls | local IPC, OK |

## Worst-case wait a reader sees
Constants: connect 5 s, first byte 5 s, 3 attempts, delays 0.3 + 0.6 s, so one failing request chain is 30.9 s; foreground files are cut at 25 s; manifest refresh is cut at 4 s.

| Case | Wait before first sound or an answer | How it is computed |
|---|---|---|
| (a) verse on the phone, airplane mode | Measured 11 ms (test). Worst, with no disk manifest copy: 0.9 s (instant failure, only the back-off). With a copy: nothing waits on the network | `manifest()` returns the disk copy, `has()` is true, no request needed |
| (b) first-ever Listen, good network | About 1 to 2.5 s (test loopback: 1.16 s for a 400 ms first byte at 300 KB/s). Real adds DNS + TLS, about 0.3 to 0.6 s once. One manifest request, then two parallel files (the first sound waits for the slower of the verse's two files) | |
| (c) first-ever Listen, weak network, packets lost | One lost request per step: 5 + 0.3 + a good attempt, so about 6 to 11 s for the manifest, then another 6 to 11 s for the files. Truly bad: **up to 30.9 s for the manifest (no deadline on this path) plus 25 s for the files, about 56 s** before "failed". The user sees "Getting audio" with the progress line the whole time | N1 |
| (d) Bengali verse missing on the server | If the manifest lists it and the server answers 404: no extra wait (404 not retried), Sanskrit plays, note "partial". If the manifest lacks it: up to 4 s extra when the last try was over a minute ago (0.9 s in airplane mode), 0 s inside the first minute after open. Only then Sanskrit plays | `listen_controller.dart:336-344` |
| (e) manifest on disk is stale | Disk copy used at once, so 0 s on a downloaded verse. A page whose file is missing from the stale copy: up to 4 s, or "partial" with no refresh inside the first minute after open although the server has it. A re-recorded verse whose new hash is already in `_manifest`: re-download (about 1 to 2.5 s good network); before the background fetch lands, a mismatch error ("failed", not retried) | N6 |

## Check list from the brief
- listen_timing_test.dart proves (a): yes, `a verse on the phone plays at once with a dead network`. Production constants (it passes only a base URL and key; defaults 5 s / 5 s / 3 attempts), all requests hang, under 500 ms asserted, 11 ms seen. It does not prove airplane mode as such (hang, not refusal), but hanging is the harder case.
- It does not prove (d): `a file the server lacks (404) plays the rest with a note` uses Hindi, and the file is still in the manifest. The case where the manifest lacks the file, and the 4 s refresh, have no test. No Bengali test.
- `a dead connection is dropped and retried` uses `stall: 1 s`, a shortened constant, so the production 25 s deadline and 31 s chain have no test.
- 25 s per-file deadline: present (`listen_controller.dart:361-366`). It bounds the foreground wait and, via `Future.wait(...).whenComplete(endForeground)` (`:376-378`), also bounds how long the tap holds the prefetch off (so a stuck tap cannot freeze the chapter download for more than 25 s). Caveats N4 and N5.
- A stalled background prefetch cannot block a foreground tap: the foreground uses its own `_Pool(3)`, the prefetch only waits for the tap (`_waitTurn`), the retry no longer force-closes the client, and `dart:io` does not cap connections per host. One exception: if the tap wants a file that the prefetch is downloading right now, `ensure()` shares that in-flight future (`audio_store.dart:366-373`), so the tap inherits the stall until the 25 s deadline (N5).
- PR 44 background service and Stop: the media session itself does not download. On Stop/idle it sets `controls: []`, `playing: false`, `idle` (`media_session.dart:41-50`). But `ListenController.stop()` (`listen_controller.dart:539-548`) does not touch `_prefetchGen`, so the chapter prefetch (2 workers, up to about 150 files, about 10 MB) keeps downloading after Stop and after the notification is gone, while the app may be in the background with no foreground service holding it. Not cancelled by `onTaskRemoved` either (it calls `stop()`). Answer: **NO, it can still keep downloading after Stop** (N2). Download all keeps running too, which is by choice (Settings button), on Wi-Fi.

## New findings (ranked)
1. [N1] P1, S. `listen_controller.dart:333` and `audio_store.dart:262-285`. First-ever Listen (no manifest copy: fresh install, or after "Delete downloaded audio", which clears `manifest.json`) awaits the network manifest with no deadline, up to 30.9 s on a bad network, then up to 25 s more for files. A new reader on weak data, the exact person the app is for, can stare at "Getting audio" for about a minute. Fix: when there is no disk copy, `await store.manifest().timeout(Duration(seconds: 4), onTimeout: () => null)` and carry on with `wanted(null)` (all paths); let the fetch finish in the background. Test: no disk copy, manifest request hangs, Sanskrit and meaning served: first sound under 8 s. Also restore the manifest to disk after "Delete downloaded audio" in the background so the next tap is not first-use again.
2. [N2] P1, S. `listen_controller.dart:539-548`, `:632-638`. Stop does not cancel the chapter prefetch; PR 44 makes this more visible because the app can now be in the background with the notification gone. Mobile data use after the user pressed Stop and left. Fix: in `stop()` do `_prefetchGen++` when the user stops during or after playback (the next Listen restarts it), or add a `WidgetsBindingObserver` that cancels it on `paused` when status is idle. Test: Listen, Stop, wait 2 s, count server requests: no growth.
3. [N3] P2, S. `audio_store.dart:262-285`, `listen_controller.dart:336`. After a failed first fetch with no disk copy, `_manifestTried` is set, so `due` is false for the rest of the session. `manifest` stays null; the re-ask code needs `manifest != null`; the tanpura (`manifest?.bed`) never starts, downloads are not checksum-checked, and the file list never arrives until the app restarts. Fix: `due` also when `_manifest == null` and the last try is over 60 s old. Test: first fetch fails, server returns, tap 61 s later (fake clock) loads the manifest.
4. [N4] P2, S. `listen_controller.dart:359-367`. `fileDeadline` starts when the file is queued, not when it starts, and the download keeps running after the timeout. A grouped page with 8 verses (16 files, pool of 3) on a slow but steady connection can fail its last files at 25 s although bytes are flowing, with "failed" instead of waiting; timed-out jobs keep their pool slot. Fix: start the timer inside the job (`pool.run(() => store.ensure(p).timeout(...))`) or reset it on every received chunk (`onBytes`). Test with production constants: 16 files at a rate that needs 30 s in total must all play.
5. [N5] P2, M. `audio_store.dart:366-373`, `listen_controller.dart:556-585`. A tap joins a stalled prefetch download of the same file and waits for that request's remaining attempts (up to 25 s). Fix: when a foreground tap asks for a path that is in flight with 0 bytes after 3 s, start an independent fetch for it (second request, first one is ignored). Or keep prefetch off the next 3 verses of the page.
6. [N6] P2, S. `listen_controller.dart:333-344`. Stale manifest: a page whose file is missing from the disk copy gets "partial" within the first minute of the open (manifest re-ask is gated on the last try, and the try at open counts), although the server may already have it. Also a re-recorded verse can hit "checksum mismatch" (not retried, shown as "failed") until the background fetch lands. Fix: re-ask when the last successful fetch (`manifestFetched`), not the last try, is older than 10 minutes, and on a checksum mismatch refresh the manifest once and retry the file.
7. [N7] P3, S. `listen_controller.dart:336-344`. For a verse always missing from the server (the 15 Bengali ones) each tap more than a minute after the previous try costs up to 4 s on a weak network, forever. Fix: gate on `manifestFetched` older than 10 minutes (as in N6), so a good manifest answer is trusted for a while.
8. [N8] P3, S. Carry-overs, unchanged since round 1: `res.drain()` has no timeout (`audio_store.dart:139`); `warmUp` fetches the 234 KB bed even when background sound is off (`listen_controller.dart:528-534`); prefetch on mobile data has no Wi-Fi check (NET-04, owner choice); Worker has no 304.

## Tests to add (use production constants, no shortened ones)
1. First use, no disk copy, manifest request hangs: first sound under 8 s (N1).
2. Manifest lacks a Bengali file, last try over 1 minute ago, server slow: Sanskrit starts within 4.5 s, note partial (case d).
3. Stop, then 2 s: no new requests (N2); `deleteAll` during a prefetch: 0 files on disk after 2 s (item 6).
4. One hung request plus one normal on the same store: the normal one finishes on its first attempt (item 4).
5. One file hangs forever: playback of the other files begins and the failed file is dropped at 25 s (production `fileDeadline`, `fake_async` or a real 26 s test marked slow).
6. Server answers 503 then 200: the tap plays; 403 fails after one request (item 8).

## Keep
Disk-first manifest with unawaited refresh; `.part` then rename plus size and hash check; one shared in-flight download per file; foreground pool separate from the prefetch; `_waitTurn` so a tap goes first; non-forced client close on retry; 25 s ceiling; the 11 ms saved-verse proof.
