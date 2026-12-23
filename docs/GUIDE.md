# Owner's guide: Shashwat in one sitting

For Nabarun, coming back after months away. It says what the app does, how a
release goes out, where things live and which rules we keep. The reasons
are in [DECISIONS.md](DECISIONS.md) (D-numbers below); progress is in
[STATUS.md](STATUS.md); every screen in detail is in [DESIGN.md](DESIGN.md).
Written 23 Dec 2026 from the code on `main` (code 40, 1.1.62).

The repo is public: never put keys, passwords, private addresses, tester
names or personal details in it.

## 1. What the app is
A free Bhagavad Gita app for Android on Google Play only (D66). Free
forever, no ads, no account, no tracking; reading works offline. All 700
verses (plus 13.0) in Sanskrit (Devanagari, Bengali script, roman), with
our own English, Hindi and Bengali meanings (drafts until your mother
reviews them, D8, D22) and Annie Besant's 1922 English.

## 2. The screens
Two views, chosen at first launch, switchable any time (D44, D78: the verse
on screen comes along).
- **Simple view**: one verse at a time, big text, Previous / Next, Listen,
  swipe. Chapters and "Full view" links under the buttons. Opens on
  today's verse each new day (D76).
- **Full view**: a bottom bar with Daily verse, Read and Feelings (D48,
  D52).
  - *Daily verse*: one hand-picked, self-contained verse a day, the same
    for everyone (D75), with the chapter wheel and the week rhythm below.
  - *Read*: "Continue where you left off", verse search (D85), Favourites,
    the 18 chapters. A chapter opens its verse list, a verse opens the
    verse screen.
  - *Feelings*: 8 feelings, 3 gentle verses each (D88), and the Tele-MANAS
    helpline.
- **Every verse screen** (both views look the same, D56): full-bleed picture
  (D63), meaning first, Sanskrit folded to one line (D18), translation
  switch under the meaning (D64), star, share as a picture (D60), Listen.
- **Header**: Language (অ A अ), text size A+ (1x to 1.75x, also pinch),
  Settings (D25, D41).
- **Reading paths**: Wisdom path (655 verses, the default) or Every verse
  (D9, D45).
- **First-use tips**: a pulse and one line on a button, a few per launch
  (D41).

## 3. Settings, top to bottom (D62, D80)
Language · Daily reminder (one a day, eases off after 3 skipped days, stops
after 7, D59) · Light or dark · Sanskrit reading: Spoken (default) or
Chanted (D39) · Soft background sound (tanpura) and volume (D43) · Download
all audio · Reading mode (Simple / Full) · Reading path · **Advanced**
(chapter audio on Wi-Fi only or mobile data too, open on today's verse,
always full Sanskrit, roman letters, show tips, delete downloaded audio) ·
the promise line · About the texts · Privacy policy (D89) · Version.

## 4. Listen
- Plays the Sanskrit, then the meaning in the chosen language, with the
  tanpura under it; the words light up as they are read (D82).
- Voices: Sanskrit spoken by Aryan or chanted by Vagdhenu, English and
  Hindi by Indic Parler, Bengali in your own voice through IndicF5 (D31,
  D39, D40). Every file -16 LUFS, peak -1.5 dB, checked before upload (D38).
- Audio is never in the app. The first Listen fetches that verse, then the
  chapter's pack in the background, and keeps it offline (D42, D74).
- Keeps playing after you leave the app, with the player in the
  notification shade and on the lock screen (D47, D90, D91).

## 5. A release, from code to testers
1. Every change goes through a pull request. App PRs must add one plain
   line per change under "Unreleased" in `docs/CHANGELOG.md` (max 500
   characters in all, no em dashes, D32) and update STATUS.md (D49).
2. Checks on the PR: tests, the UI guard (design lock + golden pictures,
   D27) and the notes check. Visual changes need your OK in chat on
   before/after pictures before merging.
3. Before a build: a department-head review of main and a walkthrough on a
   release build, including the phone's player in the shade and lock
   screen. The emulator robot (D53) for builds with many visual changes.
4. Build: GitHub, Actions tab, **Build Play bundle**, Run workflow on main.
   It names the version (D28), signs the .aab, files the notes, tags it and
   writes "Latest build" in STATUS.md.
5. Upload: download the .aab from that run and upload it in Play Console
   (Closed testing, Alpha), pasting the notes. Notes are cumulative since
   the last code you uploaded. Google reviews, then testers get it, and the
   app shows "a new version is ready" (D19).
6. Play forms that need you: the foreground service declaration for Listen
   (a short video of Listen playing with its player) and Data safety must
   match what the app does.

## 6. Where things live (names only, no secrets)
| What | Where |
|---|---|
| Code and docs | GitHub `NabarunCode/shashwat`, branch `main` (public, D67) |
| Upload key (signs the .aab) | a private folder on your PC; on GitHub only as repository secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD` (D13). Google holds the real app signing key. |
| Play Console | the app's own Google account, developer "Shashwat App" (D6) |
| Audio files | Cloudflare R2 bucket `shashwat-audio`, private, behind a free Worker on workers.dev (D42, D74). Free plan only, never billed. Its keys: on your PC and as Worker secrets, never in the repo. |
| Audio renders | a private Hugging Face dataset on your account |
| Privacy policy | inside the app (Settings), and a hosted page linked in Play Console; text in `store/privacy-policy.md` |
| Pictures | bundled in the app (`assets/`), 108 cards + 90 chapter murals (D26) |

## 7. Rules we keep
- **The promise**: free, no ads, no account, no tracking, offline reading.
  Tips may come after launch only, through Play Billing, unlocking nothing.
- **Content**: Sanskrit, our own translations, public domain only; never a
  modern copyrighted translation or commentary (D5). The app's own picks
  never show a verse that can hurt read alone (D88).
- **Quality** (D50): right on the first pass; judge by real screens and
  touch; Simple and Full behave alike; test edge cases; never let you be
  the one to find a flaw. Performance over features (D86).
- **Testing** (23 Dec): for each feature, first list what users expect
  from any good app of that kind, including outside the app (notification
  shade, lock screen, headphones), then test against that list. Say plainly
  what was not checked on a real phone.
- **UI**: no visual change without your OK on before/after pictures; an
  approved size never changes by accident (D27).
- **Money**: nothing may ever be charged to your card (Cloudflare free plan
  only, D42). Flag anything that costs tokens or money.
- **Docs**: every decision logged in DECISIONS.md the same day; replaced
  entries carry a "Now:" line.

## 8. Decided but not built yet
- **Continuous listening** (D93, after launch): a Settings toggle, off by
  default; "Listen to this chapter" on the chapter page; page and picture
  follow the audio; tanpura with no gaps; a progress bar for the whole
  session. The Daily verse plays one verse only; Listen stops at the end
  of a chapter unless a timer runs; "Listen to this chapter" downloads the
  whole chapter on mobile data too (D93).
- **Play on with a sleep timer**: designed 19 Dec, held by you until after
  launch.
- **Tips** (₹100 / ₹500 / ₹1,000): after launch only.
- Picture-card collection and recall game; Word and Everyday modes;
  Faithful Hindi and Bengali; your mother's review of all three languages.
