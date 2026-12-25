# Listen: how audio gets from a render job to a listener (D31, D38 to D42)

For reviewers. The Cloudflare side has its own note:
[cloudflare/audio-worker/README.md](../../cloudflare/audio-worker/README.md).

## 1. The whole path
```
render (Hugging Face Jobs)          ── D33, D39, D40
  │  one Opus 32 kbps mono file per verse and voice
  ▼
loudness gate tools/audio/loudness.py  ── D38: -16 LUFS ±1, peak ≤ -1.5 dBTP, ≥ 1 s
  │  a failing file fails the whole batch
  ▼
private HF dataset hinabarun/shashwat-audio-samples, v1/{sa,sa-spoken,en,hi,bn}/CC/C.V.opus
  │  export zip (chant folder renamed sa -> sa-chant)
  ▼
Nabarun's PC  OneDrive\projects\shashwat-cloudflare\upload\v1\...
  │  tools/r2/upload_audio.py: checks every path and file, uploads changed
  │  files with the admin key, manifest last
  ▼
Worker (free workers.dev) ──▶ private R2 bucket shashwat-audio
  ▲
  │  signed GET, one file at a time
phone: app-private storage audio/v1/... (same paths)
```
Why through the PC: the upload (admin) key exists only there. Nothing goes
from Hugging Face straight to Cloudflare.

## 2. In the app

| Part | File | Job |
|---|---|---|
| `ListenButton` | `lib/widgets/listen_button.dart` | Same place and size as before (48 dp, 52 in Simple). States: Listen, Getting audio (spinner), Stop. Shows the notes. |
| `ListenController` | `lib/audio/listen_controller.dart` | Builds the playlist, fetches files, plays, prefetches the chapter, runs Download all and Delete. |
| `AudioStore` | `lib/audio/audio_store.dart` | Files on the phone, the manifest, checksums, signed fetching (`WorkerFetcher`). |
| `JustAudioBackend` | same file as the controller | just_audio (ExoPlayer, no Google services). Tests use a fake. |
| `DeviceChecks` | `lib/audio/device_checks.dart` + `MainActivity.kt` | Media volume and "is this Wi-Fi", no extra libraries. |
| `AudioSettings` | `lib/widgets/audio_settings.dart` | Sanskrit reading, background sound, Download all, Delete. |

### A tap on Listen
1. If this page is already playing, stop. Otherwise stop anything else.
2. Check the media volume. Below 15%, show "Your volume is low. Turn it up
   to listen." Playback still goes ahead.
3. Read the manifest: the copy on the phone; the server is asked at most
   once a day (D74), or at once when the page has files the copy lacks.
4. The page's files, per verse: Sanskrit (spoken by default, chant if
   chosen, none if switched off, D104), then the meaning in the app language. Files the manifest doesn't
   list yet (a set still uploading) are left out.
5. Any file not on the phone (or with an old checksum) is downloaded:
   signed URL, size and checksum compared with the manifest, written to
   `.part`, then renamed. A bad file is never kept.
6. Nothing on the phone and no connection: "Connect once to get this
   chapter's audio. Reading still works."
7. Play: Sanskrit, 0.5 s, meaning, 0.5 s, next verse... On a grouped page
   the verse being read is marked. With the Sanskrit off, 1 s comes between
   pages when playing on (D104). The background track plays under it if
   one exists and is switched on.
8. Meanwhile, the rest of the chapter downloads quietly in the same voice
   and language, as one chapter pack per set (D74): 2 requests, not one per
   verse. A verse re-recorded after its pack was built comes on its own.
   It stops at the first network failure.
9. Heard to the end: those verses count as read. A new page, or leaving the
   verse screen, stops playback.

### Storage on the phone
`<app support dir>/audio/v1/` holds the same paths as R2, plus `manifest.json`
(last copy from the server) and `local.json` (path to checksum of what is on
the phone). Only this app can read it, and it goes when the app is
uninstalled. "Delete downloaded audio" removes the whole folder.
"Download all audio" runs on Wi-Fi only: one Sanskrit voice and one language,
about 65 MB, as 36 chapter packs (D74).

### Chapter packs and the daily limit (D74)
The free Worker allows 100,000 requests a day for every reader together
(reset 00:00 UTC, 5:30 AM IST; past it, error 1027 until the reset). One
file per request made "Download all" cost 1,402 requests (about 71 readers a
day would use the limit) and the chapter fetch after a tap about 150. So
each set's chapter is also one file, `v1/packs/<set>/CC.pack` (90 in all),
listed in the manifest under `packs` with size and checksum. Format:
`SHPK1\n`, a 4-byte big-endian header length, a JSON header
`{"files": [[path, size, hash], ...]}`, then the files' bytes in order. The
app keeps only the files whose checksum matches the manifest; anything else
comes on its own. With no `packs` in the manifest the app fetches files one
by one, as before. Per reader now: at most 1 manifest a day, 2 single files
for the first sound, 2 packs per chapter; "Download all" 36.

### What a listener's phone sends
Only file requests to the Worker: the path, a time and a signature. No
account, no ID, no analytics. Cloudflare sees an IP address, as any web
request does. The app needs the INTERNET and ACCESS_NETWORK_STATE
permissions for this alone.

## 3. Adding or replacing audio
1. Render, then pass the loudness gate (D38). Never hand over an ungated file.
2. Put the files in the HF dataset under `v1/<set>/CC/C.V.opus`.
3. Export, copy to the PC, run `upload_audio.py --dry-run`, then for real.
   Unchanged files are skipped. It then rebuilds and uploads the chapter
   packs that changed (`build_packs.py`). The manifest goes last.
   `build_packs.py <worker url>` alone rebuilds every pack from what is
   live (first time: about 3,500 requests, 3.5% of one day's limit).
4. Phones pick up a re-recorded verse by its new checksum the next time it
   is played. A complete new voice set goes under `v2/` instead.

## 4. Tests
- `test/listen_test.dart`: path layout, reuse offline, fetch again on a new
  checksum, refuse a corrupt download, playlist order with gaps, chant
  choice, offline note, signature matching the Worker.
- `cloudflare/audio-worker/test.mjs`: signature, expiry, path rules, admin
  upload, methods.
- Golden pictures (D27) cover the Listen button and Settings row.
