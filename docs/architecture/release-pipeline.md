# Release pipeline

How a change reaches testers' phones. Workflows live in `.github/workflows/`.
Decisions: D13 (signing), D37 (when builds run; replaced D20's upload on
every merge), D28 (version names), D32 (release notes), D49 (status line).

## The flow

```
pull request (touches lib/, android/, assets/, data/gita.json, pubspec)
   ├─ Build test APK      flutter analyze + tests (no goldens)
   ├─ UI guard            design lock + golden screenshots   (ui-guard.md)
   └─ Release notes check a line under "Unreleased" in docs/CHANGELOG.md
            │  all green, Nabarun's OK for visual changes
            ▼
merge to main   (nothing runs again here, D37)
            │
            ▼  run by hand, on main, when a Play upload is wanted
Build Play bundle (build-aab.yml)
   1. version name   MAJOR.MINOR from pubspec + patch = app commits since
                     the last version bump (D28); version code = run number
   2. release notes  lines under "Unreleased", max 500 characters (Play limit)
   3. signing        upload key rebuilt from repository secrets, checked to
                     be "CN=Shashwat App" and not a debug key
   4. .aab           saved as a run artifact for 30 days
   5. Play upload    to "Closed testing - Alpha" if PLAY_SERVICE_ACCOUNT_JSON
                     is set; otherwise Nabarun uploads the .aab by hand
   6. bookkeeping    git tag v<name>, a GitHub pre-release, the changelog
                     entries filed under the new version, and the
                     "Latest build" line in docs/STATUS.md (D49)
   7. cleanup        key files deleted from the runner, even on failure
            │
            ▼
Google reviews the release ── testers get it ── the in-app banner says
"a new version is ready" (D19)
```

## Keys and secrets (names only)

| Secret | What it is | Where the original lives |
|---|---|---|
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS` | the upload key (RSA 4096, alias `upload`) | Nabarun's PC, private folder, plus a second private copy |
| `PLAY_SERVICE_ACCOUNT_JSON` | a Google Cloud service account that can release to testing tracks of this app only | Google Cloud; setup in `docs/PLAY-AUTO-UPLOAD.md` |

Google holds the real app signing key (Play App Signing) and re-signs every
bundle. If the upload key is ever lost or leaked, Play Console can reset it;
the app is not lost. Keystores and `key.properties` are in `.gitignore`.

## Release notes

Each app PR adds plain reader-facing lines under `## Unreleased` in
`docs/CHANGELOG.md`; a PR check fails without them, and em dashes are
refused. The bundle build files them under the new version. If a build is
skipped on Play (as code 18 was), the notes to paste are every entry since
the last uploaded code, which the changelog records at the top.

## Why it is built this way

- **Builds by hand, not on every merge.** On 10 Dec, while the repo was
  private, 1,807 of GitHub's 2,000 free minutes were used, mostly by
  emulator runs and repeated builds (D37). The repo is public since 11 Dec
  (D67), so standard runners are free now, but building only when an
  upload is wanted still avoids unused version codes.
- **The bundle never builds untested code.** Tests run on the pull request;
  main only receives merged, green PRs.
- **Version names are automatic** so no two Play builds share a name, and
  PR titles feed "What's new", so they are written in plain words (D28).
- **Production stays manual.** Automation reaches the closed test only.
  Nabarun releases to production in Play Console. The app has been public
  since 24 Dec 2026 (code 45), after the 14-day closed test (D15).
- **Emulator tests** (`emulator-test.yml`: a small phone with big text, and a
  Pixel 7) and the tap-every-button robot (D53) are run by hand before a
  release that changes layout. Report-only, not a gate.
- **Play upload.** For code 32 the service-account secret was not set, so
  the build said "not uploaded" and the .aab went up by hand.
