# Release engineering, privacy and cost, final check (11 Dec 2026)
Read-only. No flutter test run (all claims settled by reading code and CI files). Main at bdfdee5 (PR 44).

## Verdict
Two things will stop code 23 before testers get it: (1) the release-notes gate in `build-aab.yml` fails today, (2) Play Console needs the Foreground service declaration with a video. Everything else in the manifest is in order.

## Owner finds
| Find | Status | Where (file:line) | Proof |
|---|---|---|---|
| F21 release notes missing from hand-offs (process) | PARTLY. Process exists (D32), but the gate will FAIL on code 23, see [R2-01] | `docs/CHANGELOG.md:20-30` (Unreleased, 10 lines); `.github/workflows/build-aab.yml:66-69` (500 char check) | Measured with the workflow's own awk: 945 characters, limit 500. No test, and no PR check for the length (only for "not empty"). |
| F25 settings survive uninstall and reinstall | FIXED (code side) | `AndroidManifest.xml:19-21` allowBackup=false, fullBackupContent=false, dataExtractionRules; `res/xml/data_extraction_rules.xml` excludes root, file, database, sharedpref, external in both cloud-backup and device-transfer | `test/android_backup_test.dart :: Android backup and device transfer are off` (reads manifest and rules body, all four domains in both blocks). Caveat: phones that already restored keep old prefs until one more uninstall after installing the fixed build; the fix cannot clean a phone that already has the data. |

## Round-1 items
| Item | Status | Where | Proof |
|---|---|---|---|
| CPM 10 / REL-01 backup off | FIXED | as F25 | `test/android_backup_test.dart` (test above) |
| REL-02 request cap, no chapter packs | NOT FIXED | `listen_controller.dart:582` (prefetch, 2 workers), `:616` (download all, 4 workers) | no test. Fine for 6-12 testers, not launch. Owner decision D-pending (CPM 32-33 mention default 10 verses on mobile data). |
| REL-03 privacy line, Worker observability, user agent | NOT FIXED | no `store/` folder; `wrangler.toml` has no `[observability]` line; no user-agent set in `lib/audio` | no test |
| REL-04 Unreleased empty | PARTLY: lines now exist (10), but 945 chars; "Last code uploaded" still says 21 (`CHANGELOG.md:17`), STATUS says 10 Dec and "Play has code 21" (`STATUS.md:85`) | | no test |
| REL-05 versioning | OK for code 23. Count of app-path commits since the version line = 15, so name 1.1.15, new, not 1.1.11. Run number code is above 22. Rebuild-of-same-commit trap remains (`build-aab.yml:150`) | `build-aab.yml:51-57` | no test |
| REL-06 key rotation list, billing alert | NOT FIXED (no AUDIO_KEY_NEXT anywhere) | | no test |
| REL-07 no release gate | NOT FIXED: no Worker test, no smoke call in `build-aab.yml` | | no test |
| REL-08 clock skew 3 day window | NOT FIXED | `cloudflare/audio-worker/src/index.js:28,50` still 3 days, hard 403 "Expired" | no test |
| REL-09 last attempt longer timeout | NOT FIXED | `audio_store.dart:64-65,83` all 5 s | no test |
| REL-10 do not add foreground service | DECIDED-OTHERWISE by owner (PR 44 added background play). Cost is the Play declaration, see [R2-02] | | `test/media_session_test.dart` covers the handler only |
| REL-11 debug-key fallback, R8, pin r0adkll | NOT FIXED: `build.gradle.kts:60` still falls back to debug; action still `@v1.1.5` tag (`build-aab.yml:159`) | | CI cert check at `build-aab.yml:122-125` catches it |
| REL-12 targetSdk 36 | OK (unchanged); STATUS drift remains | | |

## Manifest check (PR 44)
Present: INTERNET, ACCESS_NETWORK_STATE, WAKE_LOCK, FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PLAYBACK; service `com.ryanheise.audioservice.AudioService` with `foregroundServiceType="mediaPlayback"`; MediaButtonReceiver; `MainActivity` extends `AudioServiceActivity`; `ic_stat_listen` drawable exists. All as audio_service documents.
Absent: POST_NOTIFICATIONS. No runtime permission request anywhere in `lib/` or Kotlin.
- Playback with notifications denied: Android's docs say notifications tied to media sessions are exempt from the Android 13 permission, so the Pause/Stop controls should still show and playback is unaffected. Foreground service notifications that are not media sessions would be hidden in the shade (still in Task Manager). Not verified on a phone (no device here); the first phone test on Android 13+ with default settings must confirm Pause and Stop appear. No permission prompt is a plus for a "no friction" app. If the daily reminder is built later, POST_NOTIFICATIONS and a request will be needed then.
- No test asserts the service type, the permissions or that POST_NOTIFICATIONS is absent. Propose to extend `android_backup_test.dart` (or a new `android_manifest_test.dart`) with: contains `foregroundServiceType="mediaPlayback"`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK`.

## Play requirement (web, 10-11 Dec 2026 stored copies of Google's help page)
Source: Google Play Help "Understanding foreground service and full-screen intent requirements" (support.google.com/googleplay/android-developer/answer/13392821) and developer.android.com fg-service-types.
- Apps targeting Android 14+ must declare the foreground service type in the manifest (done) AND complete the Foreground service permissions declaration in Play Console, App content. For media playback: description of the feature, impact on the user if the task is interrupted, a video link, and the use case "Media playback".
- The video must show the user starting audio playback (user initiated; automatic soundtracks do not qualify). Ours qualifies: tap Listen, press Home, controls show in the notification, tap Pause/Stop.
- Not verifiable: whether the .aab upload itself is rejected without the declaration. Google's page does not say. Developer reports (Zoom forum threads) describe the app update being blocked at the review and rollout stage, not at file upload. The safe assumption is that the closed-test release cannot be sent for review until the declaration is complete. Do it before uploading code 23, using a screen recording of a build that has PR 44 (code 22 does not). Chicken-and-egg: the form can be completed before upload; the video can be recorded from a debug build of main.

## Dependencies
audio_service 0.18.19 (+ audio_service_platform_interface, audio_service_web), audio_session 0.2.4, rxdart: all from pub.dev, licences Apache 2.0 / MIT (BSD-style), by ryanheise; no Firebase, Google Play Services, analytics or crash libraries. `in_app_update` (Play) unchanged and already in the Play-only list for F-Droid. The audio_service Android code uses AndroidX media (no Google services); worth one `grep` of the built bundle for `firebase|gms` at hand-off (not run). R8: Flutter release builds shrink by default, and audio_service and just_audio ship their own consumer rules; no `proguard-rules.pro` here. Unverified without a build: do the release smoke (play one verse, background it, Pause from notification) on the signed code 23 bundle before telling testers, because minify bugs show only in release.
`build-aab.yml` has nothing that breaks on the new dependencies (no analyze step, no gradle flags, JDK 17, Flutter 3.50.2 pinned).

## New findings
1. [R2-01] P0, effort S. `.github/workflows/build-aab.yml:66-69` with `docs/CHANGELOG.md:20-30`. The workflow's own awk gives 945 characters for the cumulative Unreleased notes; the limit is 500, so "Build Play bundle" will exit 1 for code 23 before it builds. The owner would see a red run and no .aab. Fix: cut to about 6 reader lines under 500, keeping the reader-visible ones (Listen keeps playing in background with Pause/Stop; progress on Listen button; plays saved verses at once; reinstall starts fresh; one verse screen with Next running on across chapters; simpler Chapters and Wisdom path start). Drop "About the texts" and "next morning Today" if needed. Also remove the blank line at `CHANGELOG.md:28` (harmless to awk, tidy) and update "Last code uploaded" at `:17`. Add a CI check on PRs for the character count so the next PR cannot make it unbuildable.
2. [R2-02] P0 for release, effort S (owner action in Play Console). Foreground service permissions declaration plus video, see above. Nothing in repo can do it. Without it, expect the release to be blocked at review.
3. [R2-03] P1, effort S. Privacy statement vs behaviour: the new notification shows the verse title on the lock screen (visibility default) and background play adds a Notification channel "Listen". Nothing leaves the phone; Data safety answers stay valid. Still open from round 1: REL-03 (Cloudflare sees the IP). Check the Data safety form says IP processed ephemerally.
4. [R2-04] P1, effort S. No manifest test for PR 44 (above). A removed service type would crash at first Listen on Android 14+ (`MissingForegroundServiceTypeException`) and no test or CI step would catch it. Add the test.
5. [R2-05] P2, effort S. The 3 day signed-URL window and 5 s timeouts (REL-08, REL-09) remain; a phone with a wrong clock cannot Listen and sees no reason.
6. [R2-06] P2, effort S. Services exported: `AudioService` and `MediaButtonReceiver` are `exported="true"` as audio_service requires (media browsers, headset buttons). Another app can bind and browse; the handler exposes no children, so no data. Accepted, noted.
7. [R2-07] P3, effort S. Docs drift: `STATUS.md` still describes build 11 on 10 Dec and "Play has code 21"; D46 and PR 44 not reflected. Update at hand-off, with the owner's "Last code uploaded" line.

## Keep
Backup rules and their test; signing guard; run-number versioning (code 23 gets 1.1.15); no analytics or Firebase; only media-session notification (no POST_NOTIFICATIONS prompt to annoy readers).
