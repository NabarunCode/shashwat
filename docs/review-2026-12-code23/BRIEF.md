# Review brief: code 23 (department heads), 10 Dec 2026

## Product
Shashwat: Bhagavad Gita Daily. Free Flutter app for Android (Play closed test). Read and listen to 700 verses
in English, Hindi, Bengali. Two views: Simple (elders, big text, one language, Listen/Previous/Next) and Full.
Offline, no account, no tracking. Audio streamed from a private Cloudflare R2 bucket via a free workers.dev
Worker (HMAC-signed URLs), cached on device per chapter. Repo: /home/user/shashwat (branch = origin/main).

## The owner's complaint (word for word, 10 Dec)
"As you had so many mess-ups and AI slops in code 21, and then you yourself found out that there is a
hold-up period of 30 seconds (due to which the download was taking that long), I want individual
departmental heads to review their subsequent codes and corresponding codes and come back to me if there
are any such slops which you have not found out. Every time, I only have to find everything on my own side."

Code 21 shipped with: Listen took 20-60 s (a hidden 30 s timeout plus chapter prefetch loops that were never
cancelled, group playback waited for every file), Sanskrit or meaning sometimes silent, no progress shown,
no tanpura background sound, a third verse screen with a stray "Tt" icon. PR 38 and PR 39 claim to fix these.
YOUR JOB is to find the next batch of these BEFORE he does.

## Scope (widened by the owner: the WHOLE codebase)
Owner, 10 Dec: "I didn't mean only code 21. There can be codes, even much earlier than that, which probably
have not been checked." Review ALL current code in your area on origin/main, old and new: lib/ (about 8,800
lines of Dart), android/, cloudflare/audio-worker/, tools/r2/, .github/workflows/, pubspec.yaml, data loading.
Latency of Listen and of the app in general is the owner's top concern. Recent risky changes (PRs 33-39):
`git -C /home/user/shashwat diff 4bd9ef1~1 origin/main -- <paths>`. Pending, not yet a PR: the Chapters change
(path switch shown in Simple too, D45 Wisdom path default for new installs),
/mnt/project-files/chapters-simplify/draft.patch; note risks only.

## What to hunt for (every department)
- Hidden constants: timeouts, limits, retry counts, delays, sizes, caps. Name each, say if the value is right.
- Race conditions: async work that outlives its screen or verse, futures never cancelled, double taps,
  state changed after dispose, two writers to one file or pref.
- Silent failures: catch blocks that swallow errors, empty fallbacks that look like success, a missing file
  that plays nothing with no message.
- Things that only work in a test: fakes, flags, test-only branches, goldens that captured the wrong screen.
- Every path in every mode (Simple, Full) and language (en, hi, bn), both Sanskrit voices (spoken default,
  chant option), background sound on/off, first launch vs returning, offline, slow network, app backgrounded.

## Binding decisions (do not re-open)
docs/DECISIONS.md (D1-D44), CLAUDE.md, docs/DESIGN.md, test/design_lock_test.dart. Free plan only on
Cloudflare: nothing may ever be charged to the owner's card (D42). Audio -16 LUFS, peak <= -1.5 dBTP (D38).
No em dashes in app copy. Bengali in Kolkata style. Play release notes under 500 characters (D32).
Bengali audio currently missing for 15 verses (known, being re-rendered): check the app handles it well.

## Rules
Read-only: never edit the repo. Write ONLY your report file. Do not run flutter (it may not be installed);
read code. Be concrete: every finding = file:line, what goes wrong for the user, exact fix, priority, effort.
Priority: P0 = blocks, silent, or wrong for the user in a common path; P1 = he will notice, costs trust;
P2 = a careful eye notices; P3 = polish. No essays, no generic advice, no walkthroughs. Max 12 findings,
ranked. Add a "Keep" list of at most 5 lines. If you are unsure a finding is real, say "unverified" and why.

## Report format
# <Department> review, code 23
## Findings (ranked)
1. [ID] P0/P1/P2/P3, effort S/M/L. `file:line`. Problem (user impact). Fix.
## Keep
- ...

## Added 10 Dec 22:45: what the owner found himself on code 22 (the review must explain each miss)
1. Three different verse screens still (inconsistent header/buttons depending on how you got there).
2. No Previous/Next on the Full view's Today verse.
3. Listen progress ring and its text in the same colour, no spacing between them.
4. Settings survive uninstall + reinstall (Android auto-backup restores prefs: first-launch choice skipped).
5. Audio keeps playing after leaving the app.
Fixes for these are assigned elsewhere. Your job: find MORE of this kind, and for any of the five that falls
in your area, say in one line which check would have caught it.
