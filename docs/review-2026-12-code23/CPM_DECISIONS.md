# Chief PM decisions: whole-codebase review before code 23 (10 Dec 2026)

Eight departments (audio, network, data/state, UI/UX, experience, content, accessibility, release/privacy)
read the whole repo on main. Reports: `round1/*.md`. Round 2 cross-read skipped (small job, owner waiting).
No flutter run by reviewers; findings are from code. "Unverified" items say so in the reports.

## Binding fix list for code 23 (in order)

| # | Finding(s) | What is wrong for the user | Fix | Owner thread |
|---|---|---|---|---|
| 1 | NET-01, AUD-01, AUD-10 | Every Listen tap waits on a network manifest fetch first, even when the verse is already on the phone. Weak network: about 16 s per tap, up to about 30 s on first use. Same class of bug as code 21's 30 s hold. | Use the manifest on disk at once, refresh in the background, mark a failed fetch as tried, 1 attempt of 4 s for the manifest, overall deadline per file. Test: cached manifest + dead network plays a local verse in < 1 s. | Listen |
| 2 | AUD-02, EXP-04 | Audio plays on after leaving the app (his find 5). | His pick on the Listen thread's card. | Listen |
| 3 | AUD-03 | An error before the try block (full disk, bad manifest) leaves "Getting audio" forever and freezes prefetch. | try/finally around the whole toggle. | Listen |
| 4 | NET-02, AUD-05 | A retry force-closes the shared HTTP client, killing every other download in flight, including the verse being waited for. | One client per retry attempt. | Listen |
| 5 | AUD-07, EXP-05, DAT-06 | Changing language, view, voice or background sound mid-Listen keeps the old audio; stopping during tanpura load leaves the tanpura looping forever. | Stop Listen on those changes; generation check after the bed loads. | Listen |
| 6 | NET-05, AUD-06 | "Delete downloaded audio" does not stop the chapter prefetch, so storage refills right after "deleted". | Cancel prefetch and await in-flight downloads before deleting. | Listen |
| 7 | AUD-04 | No player error listener: a call, unplugged headphones or a bad file can leave "Stop" showing over silence. | Listen to playback errors and playing state; configure the audio session as speech. | Listen |
| 8 | NET-03, UX-09 | 5xx/429 never retried; missing recordings say "try again later" though retrying never helps. | One retry on 5xx/429 with a "busy" note; "Not recorded yet" for files absent from the manifest. | Listen |
| 9 | UX-01, ACC-02 | Ring and label same colour, no gap (his find 3). | His pick on the Listen thread's card. Add Listen loading/playing goldens with a fake controller (UX-02). | Listen |
| 10 | REL-01, EXP-03, DAT-02 | Settings survive reinstall (his find 4). | Done on the Listen thread (backup off). Add a manifest test. | Listen |
| 11 | EXP-01, EXP-02, UX-05 | Three header sets and no Previous/Next on Full Today (his finds 1, 2). | One verse screen per view (proposal waiting for his OK). Add a test that opens a verse from every entry point and asserts identical controls. | Verse screens |
| 12 | DAT-04, DAT-05 | With D45 (Wisdom default), the chapter wheel still counts all 700, so chapters 1, 2, 11, 18 can never fill. New-install detection must not flip existing users. | Path-aware wheel; set the default in `AppState.load()` only when `first_launch` is absent. | Verse screens (PR 40) |
| 13 | EXP-07, DAT-03, EXP-08 | "Read the full passage" in Simple loses the passage; a verse not on the path is prepended so Next jumps to 1.1; Full chapter pages stop at the chapter end while Simple runs on. | Keep a passage scope; splice by order; one rule for the end of a chapter. | Verse screens |
| 14 | EXP-06 | Theme set to "Phone": when the phone goes dark at sunset (or you change theme), the app throws you back to home, closes the open verse or Settings, and stops Listen. | Repaint in place instead of re-creating the navigator. | This review (PR) |
| 15 | DAT-01 | Opened from recents next morning, Today still shows yesterday's verse and date. | Refresh on resume when the date changed. | This review (PR) |
| 16 | DAT-09, DAT-10, UX-04 | A damaged saved date crashes every launch; a broken verse file silently opens a 5-verse sample. | tryParse and clamp; a test that the real data file loads all 701 entries. | This review (PR) |
| 17 | CON-04, CON-09, REL-04 | About says picture cards "come later" (all verses have them); two labels show Western digits in Bengali; Unreleased notes empty. | New copy; Bengali digits; changelog line. | This review (PR) |

## Owner choices (recommended default first)

1. **Chapter prefetch on mobile data (NET-04, AUD-08, REL-02).** At about 150 Worker requests per first Listen,
   about 650 new listeners in one day use up the free 100,000 cap and Listen stops for everyone until 05:30 IST
   (no charge, just failure). Default: on mobile data fetch only the next 10 verses; whole chapter on Wi-Fi.
   Later, before public launch: one pack file per chapter. Alternative: keep as is for the closed test.
2. **Faithful chip in Hindi and Bengali (CON-01).** There is no Faithful text in hi/bn, so the chip always shows
   Plain plus "not ready". Default: hide the chip in hi/bn until the text exists. Alternative: keep it.
3. **Wisdom path name in hi/bn (CON-03).** "জ্ঞানের পথ" is also chapter 2's name. Proposed: hi "सार-पाठ",
   bn "সার-পাঠ". Alternative: keep.
4. **Big-text safety (ACC-05, ACC-06).** The phone's own font size multiplies the app's 1.75x with no limit, and
   four old small targets remain in Simple (Today 36 dp, star 35 dp, 13 px level label, 40 dp "Show full
   verse"). Default: clamp the phone scale to 2x and lift those four to 48 dp (visual change, pictures first).
5. **Tap-to-call Tele-MANAS (CON-02, UX-11).** Default: a "Call 14416" button (number to be re-verified).

## Parked (after code 23)
NET-06 disk full, NET-07/REL-08 clock skew, NET-08 manifest ETag, NET-09/DAT-07 JSON off the UI isolate
(measure first), NET-11 index rewrites, NET-12 image cacheWidth, AUD-09 index races, AUD-11 double tap,
AUD-12 uploader merge, UX-03 Download-all result and Delete confirm, UX-06 teal on non-tappable things,
UX-07/UX-08 hint overlap, UX-10 bed switch hidden, UX-12 text_fields icon on mode pills, ACC-03/04/07-12,
EXP-09 end of book, EXP-10 Feelings from Simple (owner), EXP-11 Simple 8 s rule, DAT-08 DST, DAT-11 notify
storms, DAT-12 favourite on group member, CON-05 to CON-10, REL-03 privacy policy in repo, REL-05 to REL-12.

## Which of his code 22 finds the review should have caught
All five. The board that was meant to run at 18:57 stopped on a usage limit and nobody noticed for four hours.
- Finds 1, 2 (verse screens, Today Previous/Next): an entry-point parity test. Experience and UI/UX caught both.
- Find 3 (ring colour): no golden ever shows Listen loading; UI/UX, Audio and Access all caught it.
- Find 4 (reinstall): a manifest check; Release, Experience and Data caught it.
- Find 5 (background audio): `lib/` has no lifecycle handling at all; Audio, Experience and Release caught it.

## Keep
`.part` + rename + SHA-256 checks; shared in-flight downloads; tapped verse first; Worker design (HMAC, path
whitelist, one R2 read, no logs, free plan); signing guard and version tags; only two Android permissions,
no Firebase or analytics; 56 dp round header buttons; Remove animations honoured; clean verse data (700 +
13.0, 655 Wisdom, en/hi/bn Plain for all).
