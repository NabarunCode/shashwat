# Decisions log

Every locked decision, newest at the bottom, with its date and reason.
Change a locked decision only by adding a new entry that replaces it.
When an entry is replaced, in whole or in part, a "Now:" line under its
heading says what replaced it, so no entry reads as current when it is not.
D58 is not used: the wheel motion was first logged as D58 and became D61.
Reasons and research behind the early decisions are in `docs/HANDOFF.md`.

## Locked

### D1. App name: Shashwat (7 Dec 2026)
- Name "Shashwat" (eternal). Store title "Shashwat: Bhagavad Gita Daily".
- Clear on Google Play (only unrelated school apps) and in WIPO's global
  trademark database (only an Indian class 9 mark for switchgear).
- Rejected: Nitya (Play already has "Nitya Gita - Daily Shloka"), Svadhyaya
  (hard to say), Sarathi (crowded), Forever, Ananta, Akshara, Sada (taken),
  Gita Path, Gita Daily, Gita Today, Shloka (generic or taken).

### D2. Framework: Flutter (7 Dec 2026)
- Flutter, not Kotlin. One codebase leaves the door open for iPhone later.

### D3. Launch languages: English, Hindi, Bengali (7 Dec 2026)
- Bengali copy in Kolkata-style Bengali.

### D4. Manusmriti: not in v1 (7 Dec 2026)
- Left out of the first release. Any later inclusion only as history with
  context, never as daily advice.

### D5. Translations: own work and public domain only (7 Dec 2026)
- Never use, and never ask permission for, modern copyrighted translations
  or commentaries.
- English base text: Annie Besant's translation, 1922 Madras edition
  (public domain).
- Claude writes original plain-English renderings from the Sanskrit (other
  translations read only for understanding, never copied) and simplified
  modern versions of Besant.
- Status: pilot reviewed; English style decided in D8.

### D6. Google Play developer account (7 Dec 2026)
- Created on shashwatgitaapp@gmail.com (separate from the personal Gmail).
- Personal account, developer name "Shashwat App", $25 one-time fee paid.
- Declared as a non-trader for the EU. No website listed for now.
- Identity verified; account active (8 Dec 2026).

### D7. Source of truth: this repo (7 Dec 2026)
> **Now:** the repo is public since 11 Dec 2026 (D67). It is still the source of truth.

- This private GitHub repo (NabarunCode/shashwat) holds the current docs and
  code. The old folder on the PC is not kept in sync.
- Every locked decision is recorded in this file.

### D8. English translation style (7 Dec 2026)
- Faithful English: Shashwat's own translation, written by Claude directly from
  the Sanskrit. Other translations may be read to understand a verse, never
  copied or reworded.
- Plain English: a simpler version of our own text (short sentences, everyday
  words), still true to the Sanskrit.
- Annie Besant's 1922 translation is kept unchanged as a credited
  "1922 translation" option, and is the fallback until our text covers a verse.
- Simplified Besant was tried and dropped: it adds little once our own text exists.
- All of it is a draft until the Sanskrit scholar reviews it chapter by chapter.
- Data: `translations.en.faithful` / `plain` / `classic` in data/gita.json.
- Status (7 Dec 2026): Faithful and Plain written for all 701 entries (700 + 13.0).

### D9. Two reading paths (7 Dec 2026)
- Full reading: every verse in order (default).
- Wisdom path: 655 of 700 verses. All of Krishna's teaching, Arjuna's questions
  and his crisis, and a few key narrated verses (1.1, 1.47, 11.12, 11.13,
  18.74, 18.76 to 18.78). Skips battle scenes, lists of warriors and 1.33 to
  1.44, except 1.35 (Arjuna will not kill even for the three worlds), which
  stays on the path (corrected 9 Dec 2026 to match the data, D29).
- Data: `kind` and `wisdom` on every verse, `wisdom_count` per chapter.
- The daily verse can also draw from the Wisdom path.

### D10. Reading groups (7 Dec 2026)
- Verses that only make sense together (one sentence, a list of names, a
  quoted speech) are shown as one card, for example 1.2 to 1.3 (Duryodhana goes
  to Drona and speaks). Aim: easy to skim, not a textbook.
- Standard verse numbers are kept, for citing, sharing and audio.
- Data: `group` {start, end} on each verse. All 18 chapters done (43 groups,
  7 Dec 2026).

### D11. App id: in.shashwat.gita (7 Dec 2026)
- Android application id and package name `in.shashwat.gita`, used by the
  Flutter app (PR #2). It is permanent once the first build is uploaded to
  Google Play.
- Update 8 Dec 2026: now permanent. Play Console asked for the package name
  when the app was created, so `in.shashwat.gita` is reserved to our account.

### D12. App created in Play Console (8 Dec 2026)
- App "Shashwat: Bhagavad Gita Daily" created in the "Shashwat Gita App"
  developer account, package `in.shashwat.gita`.
- Default language English (United Kingdom), type App, price Free (Play
  allows a change until first publish, never after; we stay Free).
- Automatic protection left on (installer check in the Play build only;
  F-Droid and GitHub builds are signed separately and unaffected).
- Nabarun accepted the Developer Programme Policies, Play app signing Terms
  and US export laws himself.
- Next: internal testing, then a closed test (12+ testers for 14 days) before
  applying for production access. Store listing and content forms not started.

### D13. Release signing and Play bundle builds (7 Dec 2026)
- Play builds are `.aab` app bundles built by GitHub Actions
  (`build-aab.yml`, run by hand), signed with our own upload key. Google
  re-signs with the app signing key it holds (Play App Signing).
- Upload key: RSA 4096, alias `upload`, made 7 Dec 2026 on Nabarun's PC, kept
  in a private folder outside the repo plus a second private copy. It reaches
  CI only through two repository secrets. Never committed. Certificate
  SHA-256 begins `9D:5F:27:BE`.
- If lost or leaked: ask for an upload key reset in Play Console; the app is
  not lost.
- Version name from `pubspec.yaml`; version code = the workflow run number.
- Target API 36 or higher (Play's rule for new apps).
- F-Droid and GitHub APK releases will be signed separately later.

### D14. Play store setup and content declarations (8 Dec 2026)
- All 11 Play Console setup tasks done.
- Ads: none. App access: no sign-in needed. Target audience: 13 and over.
- Data safety: no data collected or shared.
- Category: Books & reference.
- Privacy policy published as a public Google Doc (text in
  `store/privacy-policy.md`).
- Store graphics: brass diya icon, feature graphic and phone screenshots
  (`store/graphics/`). Assets declared as AI-made where they are.

### D15. Closed test on Google Play (8 Dec 2026)
> **Now:** the closed test did its job: production access was applied for on 23 Dec and the app has been public on Google Play since 24 Dec 2026, with code 45 (1.1.71).

- Track "Closed testing - Alpha", available in all 178 countries.
- Release "1.0.0 closed test" (version code 3) approved by Google on
  8 Dec 2026 and live for testers.
- Opt-in link: https://play.google.com/apps/testing/in.shashwat.gita
- Production access needs 12 or more testers opted in for 14 days in a row.
  The app is not public yet.

### D16. Emulator tests on GitHub Actions (8 Dec 2026)
> **Now:** emulator tests run by hand only (D37); the tap-every-button robot is D53.

- Nabarun asked (8 Dec) for every build to be installed and tested on our
  side before it reaches his phone. Cloud sessions can't download the Android
  SDK, so the emulators run on GitHub Actions (`emulator-test.yml`, with
  reactivecircus/android-emulator-runner).
- Two emulators per run: a small older phone with the biggest system text
  (Nexus 5 size, 360 x 640 dp, Android 10, font scale 1.3) and a Pixel 7
  (Android 14, normal text). More sizes can be added to the matrix.
- Steps live in `integration_test/scenarios.dart`: Welcome, Simple and Full
  mode, English, Bengali and Hindi, light and dark, grouped verses, biggest
  text, Read tab and Settings, with the real verse data. A run fails on any
  overflowing text or if the picture or buttons move between verses.
- Every step is saved as a screenshot, plus the real phone screen after a
  cold start, the launcher icon in the app drawer, and the phone's error log.
- Runs on pull requests that change the app and by hand. About 35 Linux
  minutes a run, within the free monthly Actions allowance.

### D17. Fixes from the first phone test (8 Dec 2026)
> **Now:** Listen works (D42), so "Listen · coming soon" is gone; the placeholder motifs were replaced by real picture cards and chapter murals (D26).

Nabarun installed closed-test build 1.0.0 (code 3) on a Samsung phone. Agreed:
- Simple mode verse heading is always two fixed lines: a small label ("Today's
  verse", or "Verse" after Previous/Next, with "Back to today's verse") and
  the verse number, shrunk to fit. The screen never jumps between verses.
- Sanskrit: one half-verse per line when it fits, else split at the pada
  (quarter-verse), never mid-pada.
- Listen says "Listen · coming soon" until audio exists; no "1 min" claim.
- Where Hindi or Bengali text is missing, the English is labelled as a fallback.
- Reading passages (5 to 15 verses) for every verse, so "Continue the reading"
  always shows. Placeholder picture motifs from the Gita's own images; other
  verses get a scene picked from the verse number until the FLUX cards arrive.
- Launcher icon: the diya (adaptive icon, Android 8+).

### D18. Meaning-first verse layout (8 Dec 2026)
> **Now:** meaning first still holds. The picture sizes here are old: pictures are 2:1 (D26) and full-bleed (D63).

Design decision, approved by Nabarun after the first phone test. Most people
open the app for the meaning, so it comes first without scrolling.
- Order under the verse number: the translation in the chosen language,
  then the Sanskrit.
- Sanskrit is collapsed to its first line, with a "Show full verse" toggle
  that opens all lines in place.
- The choice is remembered per user, and Settings gets an "Always show full
  Sanskrit" switch for chanters and students.
- Sanskrit is never hidden entirely: it is what makes this a Gita app, Listen
  will read it, and many elders read it in Bengali script.
- The home screen picture becomes a shorter banner; full size stays in Full
  view and on share cards.
- As built (PR #11): applies to Simple home, the Full home card and the verse
  screen, in all three languages. "First line" means the first half-verse
  when it fits on one line, else its first pada. Simple home banner is 110 px
  high (was 170); the Full home card keeps its short 118 px picture and the
  verse screen its 150 px one. The open/closed choice and the Settings switch
  are the same setting.
- Numbering note: D16 is reserved for emulator tests (PR #9).

### D19. In-app update banner (8 Dec 2026)
> **Now:** no F-Droid build at all; Google Play only (D66). The banner itself still stands.

Nabarun asked for the app to say when an update is waiting ("go", 8 Dec).
- On opening, the Play build asks Google Play (Play Core in-app updates,
  Flutter package `in_app_update`) whether a newer version exists.
- If so, a slim bar says so with Update and Later. Update downloads in the
  background (flexible update) while reading continues, then Restart installs.
  Never forced, never blocks reading; Later hides it until the next launch.
- Nothing about the person is sent; offline or outside Play it shows nothing.
- No separate F-Droid build for now: F-Droid is postponed until after the
  Play launch. When it happens, this library goes into a Play-only flavour,
  since F-Droid accepts no Google libraries.

### D20. Automatic upload to the closed test (8 Dec 2026)
> **Now:** replaced by D37. Play bundles are built by hand on main. The build uploads to the closed test only if the service-account secret is set; for code 32 it was not, so the .aab was uploaded by hand.

Nabarun asked to stop downloading and uploading bundles by hand ("yes", 8 Dec).
- Every merge to main that changes the app builds the signed bundle and
  uploads it to "Closed testing - Alpha" (API track `alpha`) through the Play
  Developer API (GitHub action r0adkll/upload-google-play).
- It signs in as a Google Cloud service account with release rights to
  testing tracks for this app only; key in repo secret
  PLAY_SERVICE_ACCOUNT_JSON. Setup: docs/PLAY-AUTO-UPLOAD.md.
- Production stays a manual step in Play Console.
- Doc-only changes don't trigger a build, so version codes aren't wasted.

### D21. Second phone test: reading where you left off (8 Dec 2026)
> **Now, partly replaced:** Full's Today walk is the Verse of the day list (D48); the Simple view button on Full verses is one muted view link under Listen (D55); text sizes follow D56. Simple view opens on today's verse each new day (D76).

Nabarun tested 1.0.1 on his phone and listed 11 issues; the emulator run on a
small phone with big system text found 5 more. All accepted as one fix.
- The app reopens at the verse last read, in either view. Simple view shows
  it with "Today" one tap away; Full view shows a "Continue where you left
  off" card above today's verse.
- Swipe left or right in Simple view for Next or Previous (the verse screen
  already swiped).
- One text size for both views, four steps 1×, 1.25×, 1.5×, 1.75×. The A+
  button shows the current step under it. Simple body text is 20 px at 1×.
- Any verse opened in Full view (Wisdom path included) has a Simple view
  button that opens that verse in Simple view.
- Verse lists (chapters, Wisdom path, Favourites) show the meaning in the
  chosen language first and the first Sanskrit line under it, small. Never
  Sanskrit alone (same rule as D18).
- Favourites: a star on every verse (Simple, Full, verse screen), listed at
  the top of the Read tab. Saved on the phone only. Star, not heart: the
  heart is the Feelings tab.
- The "x of 18 chapters" card on Today opens the Read tab.
- Consistency: Language, Text size and Settings buttons share one shape and
  size per view; Listen and "Read the verse" are stacked full width; one-of-a-
  few settings are wrapping chips, so Bengali labels never clip; the app
  title never wraps; Simple view uses a shorter picture on short phones.
- Checked by test/ux_review_test.dart: every view, language, reading path and
  text size on a 360x640 phone at system font 1.3, failing on any overflow.

### D22. Hindi and Bengali translations written by Claude (8 Dec 2026)
The verse file had no Hindi or Bengali meanings, so both languages fell back
to English. Nabarun chose (decision card, 8 Dec) to have Claude write them.
- A Plain meaning in Hindi and in Kolkata-style Bengali for all 700 verses,
  written from the Sanskrit, the same way as the English (D8). Credited as
  "Shashwat translation (draft)" until reviewed.
- Reviewed by Nabarun's mother (Sanskrit scholar), chapter by chapter.
- Faithful and Everyday in Hindi and Bengali come later; until then those
  modes show the Plain text with the existing "shown in Plain" note.

### D23. UX review panel changes (8 Dec 2026)
> **Now, partly replaced:** header buttons are round, 56 px, no captions (D25); the bar reads Verse of the day ("Daily verse" on the bar) · Read · Feelings (D48, D55); Listen works (D42); the "Read the verse" button and the "Hard day?" card are gone (D48, D55); the walk from 2.11 became a hand-picked daily list (D48); the parked daily reminder and share card are built (D59, D60); the first open asks only for the language (D120).

Twelve independent reviewers (seven personas and five departments) reviewed
v1.0.1; the report is in the project files (ux-review-2026-12). Nabarun
approved every change ("approved all", then "do all changes as mentioned by
your panel", 8 Dec) and the recommended answer to each open call.
- Main button: "Read the verse" on Today and Next in Simple view are the
  filled saffron buttons. Listen is a quiet outlined button until audio works,
  and tapping it no longer counts as reading.
- Bottom bar: Today, Read, Feelings. Listen and Cards return on the build
  where they work. The "0 of 700 picture cards" row and the Word and Everyday
  chips are hidden until their content exists.
- Feelings: a static list of 8 feelings (anxious, before an exam, grieving,
  angry, hurt by someone close, overwhelmed, lost, tired), 3 hand-picked
  verses each, plus the Tele-MANAS helpline (14416, verified on government
  sites). "Hard day? Find a verse" on Today opens it. Draft selection,
  pending the scholar's review.
- Reading counts after 8 seconds on a verse or on Next, not on opening. The
  chapter wheel fills each spoke as verses are read ("4 of 72 verses read").
  After Today's verse is read: "Read today · Tomorrow: 2.12".
- Today's daily walk starts at 2.11, where Krishna's teaching begins, so the
  first days never land on chapter 1's battlefield verses (such as 1.46).
  Every Today card shows a one-line chapter note (draft, 18 per language).
- First week: the rhythm week starts on the install day, so nobody starts a
  week behind; after 7 days weeks start on Monday.
- Settings: Language first, "Reading mode", reading path, light or dark,
  Sanskrit, a new "roman letters" switch (IAST line under the Sanskrit, on by
  default). Sources move to an "About the texts" page in plain words; the
  tester switch stays debug-only. "(draft)" leaves every verse and is said once
  on About the texts.
- A sixth chip "1922" shows Annie Besant's translation (D8).
- Bengali and Hindi: traditional chapter names (অর্জুনবিষাদযোগ...), roman
  chapter names in English only; Plain is "সোজা কথায়" / "सीधी भाषा" so it no
  longer matches Simple; Kolkata-style wording fixes; Bengali digits everywhere.
- English fixes: 18.66 Plain ends "Do not grieve."; 1.46 Plain says
  "Dhritarashtra's sons"; "X said:" is not repeated under the speaker label.
  Chapter names: 2 "Knowing the Self", 5 "Renouncing Action", 18 "Freedom and
  Surrender".
- Look: teal marks what you can tap or have chosen, saffron is the brand and
  the one main button. Light-theme teal #0B6E72, saffron #9A5000, muted
  #4A6564 (AA 4.5:1). Darker card edges. Header buttons 48 px, targets at
  least 48 px, supporting text at least 14 px. Simple header buttons have words
  under them; Simple view gets a Chapters button. Placeholder pictures take a
  light tint per chapter and are shorter on Today. Welcome adds "Not sure?
  Start with Simple." and no longer promises word meanings.
- Parked: picture-card sets and rewards (wait for real cards), verse theme
  tags, levels or titles (status-game risk), share as picture (after real
  cards), the daily reminder (its own feature, offered on day 2).

### D24. Play pre-launch checks and integrity (8 Dec 2026)
- Pre-launch report and Protected with Play ran on the closed-test build
  with no failures.
- The optional Play Integrity and device checks in Play Console were
  deliberately left off.

### D25. Same round header buttons in both views; fluid swipe (8 Dec 2026)
- Simple view's Language, Text size and Settings buttons are now the same
  round buttons as Full view, with no words under them, all 56 px (the old
  Simple size; Full grew from 48 px, 9 Dec at Nabarun's ask). The A+ button
  still shows the level (1x to 1.75x). Nabarun's call: he prefers the round
  icons and one look in both views. This overrules the D23 panel advice
  (squares with captions for elders); the buttons keep their spoken labels
  and long-press tooltips for screen readers.
- Swiping between verses now turns like a page: the verse follows the
  finger, the next one slides in beside it, and it settles with a soft spring
  (no bounce). A short drag springs back. Previous and Next play the same
  slide (320 ms). The page leaving drifts back a little (it also faded until
  D79). In Simple
  view the header stays put while the verse moves. The full verse screen uses
  the same feel. With Android "Remove animations" on, nothing fades and the
  buttons move at once.
- Each new verse opens at its top.

### D26. Picture-card style and prompt pack (9 Dec 2026)
> **Now:** cards are rendered with Qwen-Image on Hugging Face (see the later bullets); the FLUX.1 [schnell] and home-GPU LoRA plan in the first bullets was not used. Picture slots are full-bleed since D63.

- Nabarun found the placeholder pictures vague and repetitive (the same sun
  and birds every few cards). Real cards will replace them, made in the home
  lab with ComfyUI and FLUX.1 [schnell] only, and checked by hand.
- One locked style for every card: muted risograph / halftone print, three
  faded inks (dusty teal, muted saffron, soft ochre) on warm off-white paper,
  hazy and quiet, one clear subject. Chosen by Nabarun on 9 Dec 2026 over a
  brighter gouache style after seeing both inside the real app screens. Only
  the subject, framing and lead ink change per card.
- People appear only as silhouettes or from behind, no faces; Krishna only as
  flute, peacock feather, chariot, conch or silhouette.
- Settings fixed: 1408 x 704, 4 steps, CFG 1, euler / simple, seed from the
  verse number, no negative prompt (schnell ignores it at CFG 1). WebP about
  150 KB.
- Style LoRA trained by us on our own schnell pilot images (ostris
  ai-toolkit + schnell training adapter), never a downloaded LoRA trained on
  FLUX.1 [dev].
- The 108 launch verses, their subjects and the hand-check list live in
  `design/picture-cards/`. No running cost: generation is on the home GPU.
- Picture slots in the app keep the pictures' 2:1 shape everywhere (Simple,
  Full Today card, verse screen) instead of thin fixed-height strips, which
  cut the subject. Height stops at 280 px on tablets and at a fifth of the
  screen height on short phones. Approved by Nabarun from before/after
  screens on 9 Dec 2026.
- Model: Qwen-Image (Apache 2.0), rendered on Hugging Face GPUs (his
  home RTX 4070 has 12 GB, too small for it). Small paid runs; the cost of
  each batch is reported before it starts.
- Verses outside the 108 (9 Dec 2026, "perfecto"): one halftone mural per
  chapter with about 5 variations, built from the chapter's own scenes and
  symbols, plus speaker symbols so the card shows who speaks: Krishna as
  flute, peacock feather or Krishna blue; Arjuna as the Gandiva bow or
  Devadatta conch; Sanjaya as the chariot or a lamp; Dhritarashtra as the
  palace. Variations rotate so neighbouring verses never share a picture.
- Speaker symbols tested on chapter 2 (9 Dec 2026, Nabarun chose A): Krishna's
  verses use the bamboo flute with a peacock feather in the foreground. Krishna
  blue is only a faded teal-blue tint, never a bright blue sky (it broke the
  muted three-ink look). Mural prompts push the halftone grain harder so the
  murals match the cards.

- 9 Dec 2026, approved by Nabarun ("looks ok ... let's push to build"): 90 chapter murals
  (18 chapters x 5 speaker variations) show on every verse without its own card, chosen by
  chapter and speaker and rotated so neighbours differ. Bundled as 1024 x 512 WebP (5.4 MB).

### D27. UI guard: approved design can't change by accident (9 Dec 2026)
In PR 17, making the header buttons round also shrank Simple view's buttons
from 56 px to 48 px, and Nabarun had to catch it. He asked (9 Dec) for such
slips to be caught automatically, every time, without him.
- Design lock (`test/design_lock_test.dart`): the approved values from this
  file, typed in as numbers with the decision they come from. Header
  buttons 56 px circles in both views, every language, both phone sizes, at
  1x and 1.75x text (D25); tap targets at least 48 px and text at least
  14 px on every screen (D23); Simple reading text 19 to 24 px, body 20 px
  (D21); text steps 1x to 1.75x (D21); one filled saffron main button,
  56 px in Simple and 48 px in Full (D23); bottom bar of three (D23);
  picture heights (D18, D21, D23); light colours and AA contrast (D23);
  Sanskrit always shown (D18).
- Sizes are logical pixels (dp), which Android scales by screen density,
  so 56 dp is about 9 mm on every phone and tablet; the phone's font size
  setting scales text on top. Locked sizes are minimums: bigger is fine,
  smaller fails. Header buttons must also match each other (D21).
- Tablets and sideways phones (Nabarun's question, 9 Dec): the app is laid
  out at most 600 dp wide, centred on the background, so lines stay
  readable instead of stretching. Every phone is narrower, so phones are
  unchanged (all 59 phone screenshots identical before and after).
- Older breaks found when the guard was added (40, such as 12 px labels on
  the translation chips and 40 px chip height) are listed in the test. The
  list can only shrink: a new break fails, and a fixed one must leave the
  list.
- Golden screenshots (`test/goldens/`, 83 screens): Simple, Full and the
  verse screen in English, Hindi and Bengali, dark and light, a small phone
  with big system text and a normal phone, plus 1.75x text, Read, Feelings,
  Settings and Welcome; and a very small phone (320 dp), a very large phone
  (448 dp), 7 and 10 inch tablets. Any pixel change fails until the new pictures are
  committed.
- `ui-guard.yml` runs both on every pull request that can change the app,
  and posts before/after pictures (with what moved in magenta) of every
  changed screen as a PR comment. A PR that changes approved pictures gets
  a yellow "UI approval" status (pending, not a failure) until Nabarun has
  looked and added the label `ui-approved`. Red means a real fault only.
- The signed Play build (`build-aab.yml`) runs every test including the
  goldens, so a stale picture also stops the closed-test upload.
- Rule for every AI working on the repo (CLAUDE.md, HANDOFF-CHATGPT.md):
  check each UI change against this file and the earlier approved sizes;
  never shrink or change an approved element as a side effect; a changed
  locked value needs Nabarun's OK, an entry here and the test updated in
  the same PR.
- Cost: about 3 to 4 Linux minutes a PR, inside GitHub Free's 2,000 a month.
  Pictures for the PR comments live on the `ui-diffs` branch, never merged.
- Update 9 Dec 2026 (Nabarun: he will not click an approval on every PR):
  the `ui-approved` label and the yellow "UI approval" status are gone.
  The design lock stays a hard red failure, and so does a screen that
  changed while `test/goldens/` was not updated. Intended picture changes
  are informational: the guard still posts before/after on the PR, and the
  thread making the change shows Nabarun the before/after in chat. His OK
  in chat is the approval; no label or click on GitHub.

### D28. A new version name for every Play build (9 Dec 2026)
Builds 7, 11 and 12 all showed "1.0.1" in Play Console, which looked as if
nothing was being fixed (Nabarun, 9 Dec).
- `pubspec.yaml` holds MAJOR.MINOR.0. Raise MINOR by hand for a release
  with new features (1.1.0, 1.2.0 ...).
- `build-aab.yml` sets the patch by itself: the number of app changes
  merged since the version line in `pubspec.yaml` last changed, so every
  build from main gets a new name (1.1.0, 1.1.1 ...), whether it is
  uploaded by the workflow or by hand. The version code stays the run
  number. (First built 9 Dec as tag-based; changed the same day because
  the automatic upload is not set up yet, so tags never got made.)
- Every build from main is tagged `vX.Y.Z` and a GitHub release lists the
  merged PR titles since the last version. The same list is sent to Play
  as "What's new" when the workflow uploads. `CHANGELOG.md`
  holds the history before 1.1.0.
- The next build (PRs 17 to 19) is 1.1.0.

### D29. ChatGPT review fixes: reading groups, full passage, big text (9 Dec 2026)
ChatGPT reviewed the app; Claude checked each point against the code and
Nabarun approved the fixes (9 Dec).
- Reading groups (D10) are one page on the Full verse screen too, as in
  Simple: all verses of the group in one passage, each verse's own number
  small and teal before its words. Next goes to the verse after the group
  (1.26 to 1.30, then 1.31). Chapter and Favourites lists show a group once
  ("1.26" over "to 1.30"). A group is starred on its first verse.
- "Read the full passage" shows every verse of the passage, also on the
  Wisdom path (before, 1.1 to 1.11 showed only 1.1). Back returns to where
  the reader was.
- Big text on short screens (under 720 dp high): the picture's height cap
  is 20% of the screen divided by the text size (about 11% at 1.75x), so
  the meaning starts above the fold (D18). Tablets and taller phones keep
  D26 as it was.
- Dark mode dims the picture by 15%, so a light card is not the brightest
  thing on a dark screen.
- 18.66 *mā śucaḥ* is "do not grieve" in every language: Hindi
  "शोक मत करो", Bengali "শোক কোরো না" (they said "fear"). 16.5 has the same
  words and now says the same in all three (it said "worry").
  For the scholar to confirm. Also for her: 1.46 *dhārtarāṣṭrāḥ* is
  "Dhritarashtra's sons" in English but "brothers" in Hindi and Bengali,
  and "cousins" in English 1.36, 1.37 and 2.6 (left as is).
- Locked in `test/design_lock_test.dart` (short screen 720 dp, dark dim
  0.15); `test/reading_groups_test.dart` checks groups, the full passage
  and 18.66.

### D30. One-time swipe hint on the verse screen (9 Dec 2026)
Nabarun asked how readers learn they can swipe between verses (D21, D25)
instead of pressing Previous and Next.
- The first time a verse is shown, in Simple view and on the Full verse
  screen, the page slides about a third of the way toward the next verse
  (the next verse peeks in), then springs back. A line with a hand icon
  sits at the bottom of the verse area: "Swipe to see the next verse",
  Hindi "अगला श्लोक देखने के लिए स्वाइप करें", Bengali "পরের শ্লোক দেখতে
  সোয়াইপ করুন".
- It never covers Listen, Previous or Next, and nothing locked changes size.
- It goes for good on the first swipe, Previous, Next or a tap on the line
  (flag `swipe_hint_seen` on the phone). Not shown on the last verse.
- With "Remove animations" on, the line shows but the page does not move.
- Checked by `test/swipe_hint_test.dart` and two goldens (`hint-*`).

### D31. Listen-mode audio: voices and delivery (10 Dec 2026)
> **Now:** spoken Sanskrit (Aryan) is the default and the chant an option (D39); the Bengali voice is Nabarun's own (D40).

Nabarun heard the 2.47 samples on 9 Dec 2026 (files in project files
`audio-samples/`).
- Sanskrit: chanted in its metre by Vagdhenu (IISc, Prof. Prathosh A P;
  code Apache-2.0, built on AI4Bharat IndicF5 MIT and NVIDIA BigVGAN MIT).
  The voice is the author's own: credit him in About the texts. Approved.
- English and Hindi meanings: AI4Bharat Indic Parler-TTS (Apache-2.0),
  read from our own Plain text. Approved.
- Bengali meaning: Parler's default voice (Aditi) rejected as too
  artificial. Bengali voice replaced by D35.
- His mother checks the Sanskrit pronunciation, a chapter at a time.
- Delivery: no audio inside the app (install stays about 20 MB). One Opus
  32 kbps file per verse and language on Cloudflare R2, Standard storage
  class only so it stays in the free tier (about 125 MB in all, about
  70 KB per verse). Never bundled in the app. Listen fetches that verse
  first and plays it, then the rest of the chapter downloads in the background and stays on the phone
  for offline use. A listener downloads only Sanskrit plus their one
  language (at most about 65 MB). Same in Simple and Full. Settings:
  "Download all audio" (Wi-Fi only) and "Delete downloaded audio".
- If media volume is muted or very low when Listen is tapped, a gentle
  note shows and audio still plays: "Your volume is low. Turn it up to
  listen." / "आवाज़ बहुत धीमी है। सुनने के लिए वॉल्यूम बढ़ाएँ।" /
  "আওয়াজ খুব কম। শুনতে হলে ভলিউম বাড়ান।"
- Design reference: infographic at
  https://claude.ai/artifact/5WBJfAUF3AaSWaMUqyNjxS
- Grouped pages (reading groups, "Read the full passage", Wisdom path)
  have one Listen that plays a playlist, chant then meaning, verse by verse
  (2.20 chant, 2.20 meaning, 2.21 chant, ...), about half a second apart.
  The verse being read is highlighted. The whole group is fetched before
  it plays. Nabarun chose this order (A) on 10 Dec over all chants first.
- On the phone, files keep the server layout in the app's private storage:
  `audio/v1/{sa,en,hi,bn}/{chapter}/{verse}.opus` (for example
  `audio/v1/sa/02/2.47.opus`). A small index file lists every file's size
  and SHA-256 checksum. Downloads are checked against it (a bad or partial
  file is discarded and fetched again), and a re-recorded verse replaces
  only that file. `v1` allows a later full voice set without mixing.
  Settings shows the space used.

### D32. Release notes with every build (10 Dec 2026)
Nabarun: every build hand-off must come with release notes, kept in the repo,
without him having to ask.
- `docs/CHANGELOG.md` holds reader-facing notes, one entry per Play build
  ("## 1.1.5 (code 18), 9 Dec 2026"), English (India), no em dashes, at most
  500 characters per build (Play's limit). Codes 16 to 18 backfilled.
- Every pull request that changes the app adds lines under "## Unreleased";
  the "Release notes check" workflow fails the PR without them.
- "Build Play bundle" stops if "Unreleased" is empty, uses those lines for
  the GitHub release, Play "What's new" (en-IN) and the run summary, then
  files them under the new version and code and commits the changelog.
- Every hand-off message carries the notes ready to paste. When Nabarun
  skips builds, he gets every entry since the last code he uploaded.

### D33. First audio release: all 700 verses, rendered on Hugging Face (10 Dec 2026)
- The first audio release covers all 700 verses at once, not a sample.
- Rendered on Hugging Face paid compute (about $8 one-time), not on
  Nabarun's PC.
- Build 18 is skipped for Play. The next Play upload is the first build
  with audio.
- D32 is reserved for release notes (PR #28).

### D34. UI design document (10 Dec 2026)
Nabarun asked for a design document for the whole app: where everything
sits, how screens lead to each other, what each control does, and the menu
structure.
- `docs/DESIGN.md` is the written UI spec: screen inventory, navigation
  map, menu and settings tree, per-screen layout with approved sizes, every
  control and its action, states, Simple vs Full and the gradual reveal,
  and planned parts (Listen) marked as planned. It describes the app on
  main; it does not change any locked value.
- Visual version: a clickable screen-flow map with golden-test screenshots,
  https://claude.ai/artifact/TZ9n9tUExirqfCYSTGBWRk
- Any PR that changes a screen, a route, a control or a locked size updates
  DESIGN.md in the same PR; the visual map is refreshed after it merges.

### D35. Bengali voice: a cloned Kolkata voice (10 Dec 2026)
> **Now:** replaced by D40 (IndicF5 with Nabarun's own voice; BanglaBox rejected for its Bangladeshi accent).

- All Indic Parler Bengali voices (Aditi, Arjun and the rest) rejected.
  Nabarun liked Arjun's deep style but not the voice itself.
- Chosen: clone a real Kolkata male voice. Nabarun records his own voice
  (10 Dec), so no separate consent form is needed. Reference clips: the
  4-clip script in project files `audio-samples/bengali-voice-clone-script.md`,
  8 to 11 seconds each (these models cut the reference at about 12 s),
  1 second of silence at the end, 2 or 3 takes per clip. Clip 3 (calm Gita
  advice) is the closest match to the real job.
- Model bake-off before the full render: the same clip and the same 3 verses
  through IndicF5 (AI4Bharat, MIT, trained partly on Indian Bengali) and
  BanglaBox `Banglabox/chatterbox-bangla-tts` (MIT; scores higher than
  IndicF5 in its own paper, arXiv 2610.09211, but trained on Bangladeshi
  speech). Nabarun picks by ear, judging the Kolkata pronunciation most.
  Not usable: DhVaani (non-commercial licence), svara-TTS (no clear
  licence), Vachana (not open).
- Fallback: Google Chirp 3 HD bn-IN male voices.
- Rejected: Gemini voices (Bangladeshi accent only). Rule: Bengali audio
  is Kolkata accent only, never Bangladeshi.

### D36. Audio hosting limits checked (10 Dec 2026)
- Cloudflare R2 free tier checked against Cloudflare's docs on 10 Dec:
  10 GB storage, 10 million reads a month, free egress, Standard class
  only. Our audio (about 125 MB) fits well inside it.

### D37. Spend fewer GitHub Actions minutes (10 Dec 2026)
> **Now:** the repo is public (D67), so standard Actions runners no longer use paid minutes. The by-hand rules here still stand.

GitHub warned on 10 Dec: 1,807 of the 2,000 free minutes used this billing
cycle (private repo). Most went to emulator tests (about half) and to builds
re-run on every push to main. From now on:
- Emulator tests run by hand only (Nabarun already skipped them, 9 Dec).
- "Build test APK" runs analyze and tests only on pull requests that touch
  the app or its tests; it builds APKs only when run by hand. Nothing runs
  again on main after a merge.
- "Build Play bundle" runs by hand only, on main, when a Play upload is
  wanted; no tests in it (they ran on the PR). This replaces the automatic
  build on every merge (D20) and keeps D32 release notes.
- UI guard (design lock and goldens) runs once per PR push, no longer on
  label changes. Every PR workflow cancels a run when a newer push arrives.
- Doc-only pull requests run nothing.
- Expected cost: about 10 minutes per app-PR push, about 8 per Play build.

### D38. Audio loudness gate (10 Dec 2026)
Nabarun heard that the Hindi audio was far too quiet. Measured: Hindi -33 to
-38 LUFS, English -15 to -19 (peaks up to 0 dBTP), Sanskrit -16 to -17. The
full render had only been checked for file counts, and no review step
listened to audio. From now on:
- Every audio file in every language and voice is normalised to -16 LUFS
  integrated, true peak at or below -1.5 dBTP, Opus 32 kbps mono.
- An automatic gate (`tools/audio/loudness.py`) measures every file before a
  batch is uploaded or handed off: outside -16 LUFS ±1, a peak above
  -1.5 dBTP, or shorter than 1 s fails the whole batch.
- Hand-offs quote the gate numbers. Nabarun must never be the one to find a
  measurable fault; the same rule applies to any generated batch (audio,
  pictures): check it objectively before showing it.
- All 2,103 rendered files (sa, en, hi) re-normalised on 10 Dec.

### D39. Spoken Sanskrit by default, chant as an option (10 Dec 2026)
> **Now:** Settings has a third choice, "Off, meaning only" (D104).
Nabarun found the Vagdhenu chant too much like a South Indian puja
recitation. Vagdhenu cannot change style (slower, more even and plain
versions measured the same). He compared spoken Sanskrit samples and chose
Aryan (Indic Parler-TTS, Apache-2.0): "Aryan recites slowly and steadily in
a deep, calm, devotional voice", seed 7. Decided on his card:
- Listen plays Aryan's spoken Sanskrit by default (`v1/sa-spoken/`).
- Settings offers the Vagdhenu chant instead (`v1/sa/`, kept).
- Every spoken verse must last 0.17 to 0.45 s per syllable, so a verse cut
  short is re-rendered with another seed; then the D38 loudness gate.
- Render of all 701 on Hugging Face, about $3. Pronunciation to be checked
  by ear (Nabarun, and the Sanskrit reviewer when possible).

### D40. Bengali voice: Nabarun's own voice with IndicF5 (10 Dec 2026)
Nabarun recorded four clips of his own voice (no consent form needed). Both
cloning models read 2.47, 2.20 and 18.66 from each clip. He chose IndicF5
(ai4bharat, MIT): "Indic it is", because BanglaBox sounds Bangladeshi. This
settles D35 (no Chirp 3 HD fallback needed).
- Reference: his Track 37 recording of script clip 4, declipped and trimmed
  (`input/bn-ref/track37.wav`), about 0.14 s per Bengali letter.
- Text: our Plain Bengali meaning (D22) for all 701 verses -> `v1/bn/`.
- Checks per verse: 0.09 to 0.20 s per letter, Whisper transcript at least
  0.45 similar to the text (below 0.65 listed for review), else another
  seed; then the D38 loudness gate on every batch.
- Render of all 701 on Hugging Face (a10g-small), about $3.

### D41. First-use tips and pinch to resize (10 Dec 2026)
Nabarun asked whether the app should act out a tap on the language and
text size buttons, like the swipe peek (D30). Recommendation, approved by
him on 10 Dec: no fake taps (several demos in a row feel like an ad, and
elders may think the app is acting on its own). Instead:
- One tip at a time, spread over the first days: the swipe peek on day 1
  as now; then a soft pulse on the button with a one-line bubble. The tip
  never opens the menu or changes the size itself.
- Text size tip: Simple view on the first open (after the swipe hint);
  Full view after 30 s on one verse, or from the third open. Language
  tip: from the second open.
- Each tip shows once, goes the moment the control is used (or on a tap,
  or after 12 s), and Settings "Show tips again" replays all of them.
- No tip during Listen and none in the first 10 s.
- Pinch with two fingers changes the text size, next to the A+ button.
  Same steps (1× to 1.75×, D21), stops at the ends; the button shows the
  same level.
- Built in PR #33 (first logged there as D38). The visual change waits for
  Nabarun's OK on the before/after pictures before merging.

### D42. Listen works: private audio behind a free Worker (10 Dec 2026)
Nabarun approved building Listen and the Cloudflare side on 10 Dec, with one
hard rule: nothing may ever be charged to his card. He accepted a daily cap
of 100,000 requests. Checked against Cloudflare's docs on 10 Dec:
- R2 bucket `shashwat-audio` (created 10 Dec), Standard class, private: no
  r2.dev public URL, no custom domain. R2 itself bills past its free tier
  (10 GB, 1 million writes, 10 million reads a month), so nothing reaches it
  except through the Worker. The dashboard shows "R2 Paid" at $0: normal,
  R2 is always pay-as-you-go with a free allowance; Workers stays on the
  Free plan, whose daily cap bounds the reads.
- Cloudflare Worker `shashwat-audio` on the free workers.dev address
  (`cloudflare/audio-worker`, design in its README.md; whole Listen flow in docs/architecture/listen.md). Workers Free plan: 100,000 requests a day;
  past that Cloudflare answers error 1027 instead of billing. Each request
  reads R2 at most once, so reads stay under 3.1 million a month, below
  the 10 million free. No paid plan, no Pro plan, no custom domain.
- The Worker serves a file only with the app's signature (HMAC-SHA256 of
  path and time, accepted for 3 days either side of the phone's clock).
  The key ships in the app, so this stops casual link sharing and bulk
  copying, not a determined person (accepted). Uploads use a separate
  admin key that never leaves Nabarun's PC and the render jobs.
- Folder layout (settles the pending R2 layout): `v1/{sa-spoken,sa-chant,
  en,hi,bn}/CC/C.V.opus`, `v1/bed/<name>.opus`, `v1/manifest.json` (each
  file's size and the first 16 hex digits of its SHA-256). The chant
  folder is `sa-chant` on R2 (`sa` in the render dataset). Same paths in
  the app's private storage under `audio/v1/`.
- In the app: Listen is a teal button in the same place and size as the
  old quiet one (48 dp, 52 in Simple). Tap: volume check (gentle note),
  that page's files (about 70 KB a verse), play Sanskrit then meaning with
  half a second between, then the rest of the chapter downloads in the
  background. Tap again to stop; a new page stops it. Grouped pages play
  verse by verse and mark the verse being read. Heard to the end counts
  as read. Settings: Sanskrit reading Spoken (default) or Chanted, Download
  all audio (Wi-Fi only), Delete downloaded audio (shows space used), and
  the background sound switch and volume once a bed exists in the manifest.
- The app now asks for internet and network-state permissions, used only
  for audio. Nothing about the person is sent; Listen works offline once
  files are on the phone.

### D43. Background sound: tanpura drone (10 Dec 2026)
Nabarun compared three beds (soft flute, tanpura drone, ambient pad) and
chose the tanpura drone ("tanpura drone it is .. plz lock it", 10 Dec).
- Generated by our own code, so there is no licence or credit to track.
- Plays looped under the voice, about 20 dB quieter than speech.
- Settings: a switch for the background sound and a volume control (D42).
- Served from R2 as `v1/bed/<name>.opus` and listed in `v1/manifest.json`;
  downloaded once and kept on the phone like the verse audio.

### D44. Two views only: one verse screen per view (10 Dec 2026)
> **Now, partly replaced:** the "Simple view" link is under Listen on every Full verse screen (D71).

On code 21 Nabarun opened Simple > Chapters > Wisdom path > a verse and got
the Full view's verse page, with different buttons and a "Tt" icon that
jumped back to Simple ("do we have 3 different views? I am really
confused"). He asked to keep it uniform with Simple and Full.
- There are two views only. In Simple view, a verse picked anywhere
  (Chapters, Wisdom path, Favourites) opens in Simple view itself: the
  lists close and Simple shows that verse with its usual header, Previous,
  Next and Listen. Simple never shows the Full verse page.
- Simple's "Read the full passage" now goes to the passage's first verse in
  Simple view (Next reads on), and is not shown on that first verse.
- Full view's verse page (S9) keeps its back arrow, verse number and star,
  and now has the same round 56 dp Language and A+ buttons as the home
  screens (D25). The bare "Tt" (switch to Simple) icon is removed; the
  labelled "Simple view" button stays on the Today screen and in Settings.
- A long verse number on S9 (1.26 to 1.30) shrinks to fit instead of being
  cut off. Small and tiny phone goldens now really open the verse page
  (before, the tap missed below the fold and they showed the home screen).

### D45. Simpler Chapters list; Wisdom path is the default (10 Dec 2026)
Nabarun found the Chapters list too busy and saw 16 before/after pairs.
He rejected hiding the reading path switch in Simple view: "that's most
popular option after simple view as no one wants the full reading". He
then chose the Wisdom path as the default (decision card, 10 Dec).
- Chapter rows are two lines: name (18 px) and verse count. The roman
  name and the chapter note leave the list; the note heads the chapter's
  own page (S7) with the verse count.
- One title: S4 says "Chapters"; S6 keeps only its "Chapters" app bar.
- The Full reading / Wisdom path switch stays in both views; its
  explanation line moves to Settings only.
- Wisdom path renamed where it clashed with chapter 2's name: Bengali
  "মূল শিক্ষা" (was "জ্ঞানের পথ", chapter 2's name), Hindi "मूल सीख"
  (was "ज्ञान-पथ", close to chapter 2's "ज्ञान का मार्ग"). English stays.
- New installs start on the Wisdom path (changes D9's default): the
  first launch writes it out; phones that already had the app keep the
  full reading unless they chose.
- The Today chapter wheel follows the reading path: on the Wisdom path a
  chapter is done when its Wisdom verses are read (else 1, 2, 11 and 18
  could never fill).
- Design lock: a list row half hidden under the bottom bar is not judged
  as a small tap target (it is a full-size row, cut by the list's edge).

### D46. One verse screen: Full view's verse page uses Simple's frame (11 Dec 2026)
On code 22 Nabarun still saw three verse screens ("simple, full and the
extra screen" from the Wisdom path or the reading paths). He saw before/
after pairs (Wisdom path verse, Today > Read the verse in Bengali dark,
small phone big text in Hindi, Simple and Full side by side) and said OK
on 11 Dec.
- Full view's verse page (S9) has Simple's frame: header Language, A+,
  Settings (back arrow and list or chapter name on the left); the verse
  heading with number and star; big Previous and Next with Listen under
  them. Only the body's Full extras differ (translation mode, roman line,
  word meanings).
- From a chapter, Next runs on into the next chapter as in Simple; the
  header shows the chapter of the verse on screen. Passages, feelings and
  Favourites stay bounded lists.
- A verse off the reading path is placed by order in the swipe list, so
  Next carries on from it instead of jumping to 1.1 (review DAT-03).
- The star's number row is at least 48 dp on S9, so the star stays a full
  tap target (it was 48 dp in the old app bar).
- Full view's Today tab stays a dashboard: "Read the verse" opens S9.
- A new test opens a verse from every entry point (Today, Continue,
  passage, chapter, Favourites, Feelings) in all three languages and
  checks the same header and controls as Simple home.
- Simple view walks a passage or list too (11 Dec 2026, code 23 review
  blocker B2): a passage, Favourites or a feeling opened in Simple view
  keeps its own order, so Previous and Next show every verse of the
  passage even on the Wisdom path (as D29 already did in Full view).
  Past the end, or once the reader moves to a verse outside it, the
  reading path applies again. No visual change.

### D47. Listen: progress line, and playing on after leaving the app (11 Dec 2026)
Nabarun's picks on 11 Dec, after code 22 (pictures shown first).
- While audio downloads, the Listen button keeps its headphones icon and
  "Getting audio NN%", and a 4 dp teal line fills along its bottom edge
  (option B). The old ring next to the text is gone (he found it the same
  colour as the text, with no gap).
- Once audio plays the button turns solid teal with a stop icon and
  "Stop" in the page colour (his pick B, 11 Dec, over a light teal tint).
- Listen keeps playing after leaving the app or locking the phone. The
  notification and lock screen show the verse ("Verse 2.47") with Pause
  or Play and Stop; a headset button pauses too. Pausing holds the verse
  where it is; tapping Listen in the app carries on. Swiping the app away
  stops it. Built with audio_service (MIT) as a media playback
  foreground service, which needs the Play Console foreground-service
  declaration (description + short screen recording) before upload.
- A phone call, another app's sound or unplugged headphones pause the
  player; the button and notification follow the player, not our own
  flag (review B3). While paused the button shows a play icon and
  "Resume" ("आगे सुनें"/"চালিয়ে শুনুন"), outlined like Listen. Audio session
  set to speech; the volume keys change media volume.

### D48. Verse of the day, tips switch, version in Settings (11 Dec 2026)
> **Now:** Previous, Next and Listen are pinned at the bottom like Simple view, and the "Today" button is gone (D55). The list counts from 20 Dec 2026 for everyone, not from the first launch (D75).

Nabarun's OK on 11 Dec after before/after pictures (5 pairs).
- Full view's "Today" tab is now "Verse of the day" (bn আজকের শ্লোক,
  hi आज का श्लोक), on the tab and the card's badge. Simple view's "Today"
  chip keeps its name.
- It shows only self-contained items: one verse that is a complete
  thought, or a linked group of 2 or 3 verses shown together. Never half a
  passage, no chapter 1 battlefield verses. One item a day in a fixed
  order from a hand-picked list (`lib/data/daily_verses.dart`, 150 items,
  drafted by Claude, pending the scholar's review), counted from first
  launch. Replaces D21's walk along the Wisdom path.
- Previous and Next under the card, and a swipe on the card, step through
  that daily list (not to the neighbouring verse number).
- The "Hard day? Find a verse" card is gone: it duplicated the Feelings
  tab, which stays in the bottom bar.
- Settings: "Show tips again" becomes a "Show tips" switch like the other
  rows: on while any tip is still to come, turns itself off once all are
  seen; switching it on shows them again, off marks them all seen.
- Settings shows "Version 1.1.x (code NN)" at the bottom
  (package_info_plus, BSD), as there was no other easy way to check it.
- Fix after code 25 (11 Dec, his phone test, review board UI/UX,
  Experience, Technical; his pick on the card): the step slides like
  Simple's pages (follows the finger, springs back on a short drag, next
  card already decoded) instead of fading in place, and a swipe works
  anywhere on the tab. The step no longer rebuilds the whole app (2,019
  widgets to about 340). The Continue card moves below Previous/Next, the
  card drops the chapter note and the own-translation credit line (the
  1922 licence credit stays), and after a step the badge shows "Verse
  2.18" with a "Today" button back. Parity guard:
  test/simple_full_parity_test.dart fails if a step in Full costs far more
  than in Simple, or if a swipe at the top, middle, bottom or side of any
  verse screen does nothing. The verse screen (S9) pages quietly too
  (6,013 widgets to 963), telling the home tabs when it closes.

### D49. Docs kept current by checks, not memory (11 Dec 2026)
Nabarun found `docs/STATUS.md` a day out of date ("wat a joke"), after
asking several times for the repo to reflect every change. From now on:
- The PR check "Release notes and docs check" also runs
  `tools/docs/check_docs_fresh.sh`: a PR that changes `lib/` fails unless it
  also changes `docs/STATUS.md`, and a PR whose code mentions a decision
  number above the last one in `docs/DECISIONS.md` fails unless it adds
  that entry.
- Every Play bundle build writes its code, version, date and whether it
  was uploaded into the "Latest build" line of `docs/STATUS.md`, in the same
  bot commit that files the changelog.
- What only a person can know (which code is live with testers, tester
  count) is still written by hand, and says "not verified" when unchecked.
- Cost: a few seconds inside an existing check; no new workflow runs.

### D50. Quality standard from Nabarun's skills (11 Dec 2026)
Nabarun asked (11 Dec) that the repo hold every change to the quality bar
in his skills nabarun-web-craft and nabarun-game-juice. Written into
CLAUDE.md as "Quality standard" and into the ChatGPT brief:
right on the first pass so he never finds a flaw himself; judge by pixels
and real interaction (swipe, tap, speed, sound), not code; motion with
meaning (slide, not fade in place), short and smooth, with a reduced-motion
fallback; Simple and Full behave alike; test failure and edge paths; use
the full screen without clutter; check contrast in light and dark; no em
dashes; measure what can be measured in the pipeline.

### D51. Every translation chip follows the chosen language (11 Dec 2026)
Nabarun found on code 25 that "1922" showed English after switching to
Bengali. Checked: Hindi and Bengali have our own Plain for all 701 entries
and nothing else; 1922 is Annie Besant's English (D8), and Faithful in
Hindi and Bengali only repeated Plain with a "not ready" note. He chose
(11 Dec, decision card): in Hindi and Bengali the switch shows Sanskrit and
Plain only; English keeps Sanskrit, Faithful, Plain, 1922. A saved Faithful
or 1922 choice reads as Plain there and comes back in English. A chip
returns in a language once every entry has its own text there
(test/modes_follow_language_test.dart). Standing review rule 5 in
docs/RELEASE-REVIEW.md: every mode and label follows the chosen language.

### D52. Full view keeps its bar on every reading screen (11 Dec 2026)
Nabarun found on code 27 that "Continue where you left off" opened a verse
screen with no Full view bar, which felt like Simple view. It was the D46
verse screen, which every Full entry point opens, and the chapter page and
Favourites had no bar either. He chose (decision card): Verse of the day ·
Read · Feelings on every Full reading screen; a tab tap closes the page
and lands on that tab; about 80 dp less reading space on small phones with
big text, accepted. Guard: `test/screen_map_test.dart`, one registry of
every entry point x Simple/Full x en/hi/bn. The bar keeps its 13 px labels
(a known D23 break, listed for the verse screen like the home tabs).

### D53. The emulator robot: tap every button before a release (11 Dec 2026)
Nabarun found on 11 Dec that Full view "Continue where you left off" opens
a screen without Full view's bottom bar. He approved (11 Dec) bringing the
emulator test back as a robot, on two conditions: it becomes a gate only
after several green runs in a row, and he gets no failure emails while it
is being stabilised.
- `integration_test/robot.dart`: starts the app in Simple and Full view, in
  English, Hindi and Bengali; finds every tappable thing on each screen
  (scrolling down to see all of it), taps it, follows it, screenshots each
  new screen, and goes back with the back arrow or the phone's Back.
- Fails on: any Flutter error (including text overflow), a dead end (Back
  does not return), a Full view screen without the Today / Read / Feelings
  bar on a reading screen (D52; Settings and About the texts are not
  reading screens and keep their own frame), a button that cannot be
  reached. Lists as
  warnings: no back arrow on a pushed screen, an unlabelled button, an
  animation that never stops.
- Runs on the two D16 emulators (`emulator-test.yml`), by hand and per
  release build, never per PR. Gate off until stable: findings go to the
  run summary, and a broken job does not fail the run, so no email. Repo is
  public, so the minutes are free.
- The same walk runs on the computer in about 2 minutes
  (`flutter test --tags robot test/robot_test.dart`), for checking the
  robot itself; PR checks skip it.
- 11 Dec: 3 clean runs in a row on both emulators (after a Gradle cache
  and retry fixed a Maven Central "429" build failure).
- 12 Dec, Nabarun: keep it manual, not a release gate. Run it by hand
  (Actions > Emulator test) before a release with many visual changes,
  and ask him when an emulator check is worth it. Gate stays off.

### D54. Swipes chain like a photo gallery (11 Dec 2026)
Nabarun found on code 28 that a second swipe right after the first did
nothing until the new verse had settled. Measured with real frames: Simple
view dropped a flick that came within about 450 ms of the last, Full Verse
of the day within about 250 ms, the verse screen within about 40 ms.
Causes: Simple view rebuilt a three-page pager after every verse and saved
it only once the slide rested; Full view ignored input while a step ran;
Flutter's own page snapping rounded a mid-slide flick back to the page it
was already heading to. Now a flick or a Next tap during a slide carries on
one past it, on all three screens, with the same spring as before. Guard:
`test/swipe_chain_test.dart` (three flicks 40 to 450 ms apart must move
three verses on each screen).

### D55. One look for every verse screen; no buttons that repeat it (12 Dec 2026)
Nabarun found on code 28 three things in Full view's Verse of the day that
review missed:
- "Read the verse" opened the same verse already on the card. Removed. Word
  meanings and the star are still one tap away: "Read the full passage"
  opens the verse screen at this verse. Simple view had no such button.
- The "Today" button after moving off today's item (D48, kept for Simple)
  read as a useless tag, and the item is self-contained. His call: removed
  in both views, no replacement. Previous goes back.
- Listen sat in the card and Previous / Next under it in the scroll, unlike
  Simple. Now Previous (outlined) and Next (filled saffron), 56 dp, then
  Listen, pinned under a line above the bar, the same as Simple home and
  the verse screen (D46). "Read the full passage" uses Simple's words and
  look. Pinned controls leave less scroll room on small phones with big
  text, the same as Simple.
- The card now counts as read after 8 seconds on screen (D23 rule); before,
  only the removed button counted it, so the week and wheel missed it.
Guards: `test/screen_map_test.dart` taps every card button and fails if one
opens the verse already shown; `test/simple_full_parity_test.dart` fails if
Previous, Next and Listen sit differently from Simple home on Full's Verse
of the day or the verse screen. Design lock: no filled button on the card,
Next 56 dp and filled, Listen at least 48 dp.
Same day, the screen sweep's 12 finds, all approved by Nabarun ("Agree with
all", 12 Dec, after before/after pictures):
1. Full verse screens show the meaning right after the picture; the
   translation switch sits under it (more meaning on small phones).
2. Simple's bottom fade shows only while there is more to scroll, and is
   shorter (the passage link looked switched off).
3. Full bar label "Daily verse" in English (did not fit on small phones).
4. "Roman letters" switch hidden in Simple view (Simple never shows it).
5. No tag on the Verse of the day picture; Simple's heading (label, number,
   star) above it instead.
6. One view switch: Full's "Simple view" is a muted link under Listen,
   where Simple keeps "Full view"; no Tt icon; Settings calls it "View".
7. Simple's star row 48 dp, like the verse screen.
8. The verse screen has Simple's "Read the full passage (a to b)" link, not
   inside a passage already.
9. The chapter wheel opens the current chapter; "All chapters and verses"
   removed (the Read tab is in the bar).
10. Tester switch: already debug-only, no change.
11. "Tap to switch" removed.
12. Full title bold like Simple; no stars on Favourites rows; Feelings rows
    say "3 verses" instead of verse numbers.
Approved by Nabarun in chat 12 Dec (removals, layout and the 12 finds).

### D56. One frame for every verse screen (12 Dec 2026)
On code 30 Nabarun found Full's Daily verse still unlike Simple: a smaller
title ("Shashwat" 24 px against 28), buttons at a different height, the
verse inside a bordered card, smaller text (16 px against 22) and Sanskrit.
Rule (Nabarun, 12 Dec 11:34 UTC): the two views differ only in which
features they show, never in text size or legibility. A senior may use
Full view and a young reader may prefer Simple, so the meaning and
Sanskrit are exactly the same size in both at every A+ step, and the A+
step (1x to 1.75x) is one setting that survives a view switch
(`test/text_size_survives_view_switch_test.dart`).
Decided (in this change, pending his OK on the pictures):
1. One header widget for both homes (`HomeHeader`): 28 px title, 16 px
   date, 56 dp buttons top-aligned so big phone text never moves them;
   pinned above the scroll in Full too (it scrolled away before).
2. No card or border around Full's Daily verse; it sits on the page.
3. Every size of the verse frame lives in `lib/widgets/verse_frame.dart`
   (`VerseFrame`): 20 dp margins, picture radius 20, 14 dp gaps, meaning
   body + 2 (22 px at 1x) at line height 1.5, Sanskrit body size, notes and
   credit 17 px, controls 12 dp under the line. Simple home, Full's Daily
   verse and the verse screen all read it.
4. The verse screen's buttons sit exactly where the home's do; it gets the
   same line over its controls and the same "more below" fade.
5. The own-translation credit line shows on Full's Daily verse too, as in
   Simple (D48 had left it out there).
Side effects, intended: Simple's controls sit 12 dp under the line (was
24), so Simple shows a little more text. On a small phone at the biggest
text, Full shows fewer meaning lines than before (same size as Simple now;
Full also has its bar).
Guard: `test/simple_full_parity_test.dart` "one frame in every view"
compares, against Simple home, the three header buttons (size, height,
position), the title, heading and picture positions, picture corners,
reading text size and whether the verse sits in a card, on a normal phone
and a small phone at 1.75x, in en, hi and bn.

### D57. Reviews must catch what Nabarun catches (12 Dec 2026)
Nabarun, 12 Dec: the review panels and the screen sweep keep missing what
he finds by eye. Why they missed (checked against his finds): every test
was written after a find and checked only that one thing; reviewers looked
at one screen at a time, were the same model that built it and knew why it
was built that way; nothing asked whether a control earns its place; and
no review was ever tested against his past finds. What changes:
- `test/view_diff_test.dart`: reads every visible element (text, icon,
  picture, button, box: size, place, font, weight, colour, corner, edge,
  pinned or scrolling, order, gaps) on Simple and Full for the same verse
  (Verse of the day, the verse screen) and on Chapters, a chapter page and
  Settings, en/hi/bn, normal phone and small
  phone with big text at 1.75x. Fails on any difference not in its short
  allow-list (which features each view has). Differences on main when
  it was added sit in `test/view_diff_known.txt` (a ratchet: lines may only
  be removed; PR 63 removes most).
- `test/control_purpose_test.dart`: on every screen in both views, all
  languages, both phones, and after one Next: no button that opens what is
  already on screen, no two buttons that do the same thing, no pill or teal
  text that does nothing, nothing tappable that looks like plain text, no
  tag on the picture, no short label said twice.
- `tools/review/replay_finds.sh` runs both checks on the commit before each
  of his past finds (`tools/review/past_finds.tsv`) and prints the hit rate.
  A new check is trusted only after it catches his past finds. Every new
  find of his gets a line there in the same PR as its fix.
- Release review adds a fresh-eyes reviewer with no build context
  (`docs/review-fresh-eyes.md`), scored against the same history.
- Adding a line to either allow-list is a design decision: his OK in chat
  and an entry here, like a locked size (D27).

### D59. Daily reminder (12 Dec 2026)
Nabarun approved the sample on 12 Dec ("Agree with all"). Settings, after
Light or dark: "Daily reminder" with one switch (off by default), a time
row (7:30 AM default, the phone's time picker) and one line on how it
backs off. The notification carries the verse of the day itself: title
"Daily verse · 2.47" (the tab's own name in each language), body the Plain meaning in the reader's language,
one "Read" action that opens the app. Every open plans the next week
afresh: the next 3 days, then days 5 and 7, then nothing, so after 3 days
without opening it comes every other day and after 7 it stops until the
next open. Inexact alarms only (no exact-alarm permission); Android 13 and
newer ask for notification permission only when the switch is turned on;
if refused, the switch stays off with one line on where to turn it on.
Reminder ids 7001 to 7005 only: never cancel all notifications (Listen's
media notification). `lib/reminder/reminder.dart`,
`lib/widgets/reminder_settings.dart`, `test/reminder_test.dart`.

### D60. Share a verse as a picture (12 Dec 2026)
> **Now:** the picture is 9:16 and full bleed (D69).
Nabarun approved the sample on 12 Dec. A share icon sits beside the star
on the verse heading (same row, same 48 dp tap target, muted like the
star), so it is in the same place on Simple home, Full's Daily verse card
and the verse screen. It sends a PNG 1080 px wide to the phone's share
sheet with a short caption ("Bhagavad Gita 2.47"): the verse's own picture
(card, else chapter mural), the Plain meaning in the reader's language, the
Sanskrit in the reader's script, and the diya and "Shashwat" (no "Free, no ads"
line, his call 12 Dec). Always dark so it looks the same in every chat; the height follows
the text, so no empty band. Grouped verses share the whole group. While the
picture is made the icon turns into a small spinner (feedback on the
element that acted, no double share). Painted off screen, nothing leaves
the phone except what the reader sends. `lib/share/share_card.dart`,
`ShareVerseButton` in `lib/widgets/reading_controls.dart`,
`test/share_test.dart`.

### D61. A finished chapter's spoke draws itself (12 Dec 2026)
Nabarun approved the sample on 12 Dec. When a chapter becomes finished,
the next time the wheel is wholly on screen (it can sit below the fold, so
it waits rather than playing unseen) its spoke draws itself once: saffron
grows out from the hub over the teal in about 0.6 s, then the outer ring
glows once, under a second in all. With "Remove animations" the spoke is
simply there. Seen chapters are kept per reading path; the first time the
wheel shows after this update, everything already finished counts as seen,
so nothing replays. In light mode the glow turns a stronger saffron, never
paler than the cream page. `ChapterWheel` in
`lib/widgets/chapter_wheel.dart`, `test/wheel_motion_test.dart`
(`WHEEL_FRAMES=1` writes the real frames).

### D62. Settings ordered by how often readers need them (12 Dec 2026)
Nabarun asked to re-assess Settings by popularity and need. The app has no
tracking, so the order is a reasoned ranking, approved by him on labelled
before/after pictures with every row visible (12 Dec 17:30 UTC):
Language (it relabels everything below); Daily reminder (new, and the
setting habit readers change most); Light or dark; the Listen group
(Sanskrit reading, Soft background sound + volume, Download all audio,
Delete downloaded audio); View and Reading path (both also one tap away on
home and Read/Chapters, so here they are a backup); the two Sanskrit display
switches; Show tips (moved up beside the other switches); then the promise
line, About the texts and the version. Nothing removed or resized.
Lesson: the first pictures left out the audio rows, which only appear once
audio exists, and he caught it. Guard: `test/settings_all_rows_test.dart`
wires Listen to a fake server with a background sound and one saved file,
then checks every row and their order in en, hi and bn.
Now: the Sanskrit switches, Show tips and Delete downloaded audio live in
Settings > Advanced (D80).

### D63. Full-bleed pictures (12 Dec 2026)
Nabarun approved the sample on 12 Dec ("full bleed pic, yes... just ensure
no pixelation"). On every verse screen (Simple home, Full's Daily verse,
the verse page) the verse's own bundled picture runs edge to edge, from
the top of the screen down to its 2:1 slot, which stays the same size and
place (locked sizes unchanged). Below it a 32 px copy of the same picture,
stretched, glows through a see-through reading card (ground colour, 93% in
light, 86% in dark); a ground scrim (93% / 88%) sits behind the header and
verse heading. No new images, no downloads. The sharp picture is never
enlarged past 1.5x its pixels: on very sharp phones and wide tablets it
stops growing and fades into the soft copy. Scrolling moves the picture up
at half speed and fades it; "Remove animations" just scrolls it. The
picture follows swipes and slides in the same frame. No decorations (the
lotus and leaves were dropped). Simple and Full identical. `BleedBackdrop`
and `BleedWindow` in `lib/widgets/bleed.dart`; `test/bleed_test.dart`
checks the 1.5x cap and 4.5:1 text contrast over a black or white pixel.

### D64. The translation switch stays under the meaning (12 Dec 2026)
Nabarun asked why Full view's translation switch (Sanskrit / Faithful /
Plain / 1922) sits under the meaning, where readers find it only by
scrolling. It moved there in D55 (sweep item 1) so small phones show more
meaning. He saw before/after pictures of three options, on the full-bleed
picture (D63) too: the switch above the meaning, the same without its
"Translation mode" caption, and a "Plain ▾" pill in the verse number row.
Above the meaning, a small phone at the biggest text shows no meaning on
the first screen. He confirmed: keep the switch under the meaning, as it is
("let the translation mode be below text as it is at present ... confirmed",
12 Dec). Simple view still has no switch. Nothing in the app changes.
Pictures: project files translation-mode-above/ and translation-mode-bleed/.

### D65. One Chapters title in both views (12 Dec 2026)
Nabarun's find on 12 Dec (via the view diff, D57): Simple's Chapters page
named itself in a dark app bar at 18 px while Full's Read tab showed a
24 px saffron "Chapters" heading under the header. Both views now show the
same 24 px saffron heading in the same place; Simple's page keeps only Back
in its bar. Cost: the Back row means about one chapter row fewer fits on a
Simple screen. `ReadTab` in `lib/screens/read_screen.dart`; the view diff
known list (`test/view_diff_known.txt`) is now empty.

### D66. Google Play only; no F-Droid (10 Dec 2026, logged 17 Dec)
Nabarun, 10 Dec: no F-Droid, Google Play only. Replaces the F-Droid part
of D19 and the plan's F-Droid launch. There is no F-Droid build or
flavour, so Google libraries such as `in_app_update` are fine. The "Buy me
a coffee" link may go only on the website and GitHub, never in the app.

### D67. The repo is public (11 Dec 2026, logged 17 Dec)
Nabarun made NabarunCode/shashwat public on 11 Dec, after the free GitHub
Actions minutes for private repos ran out (D37). Standard runners are free
for public repos. Still no secrets in the repo: keys live only in
repository secrets and on his PC (D13, D42). Updates D7.

### D68. More room for the meaning; Pause; Continue on Read (18 Dec 2026)
ChatGPT reviewed main on 15 Dec; Nabarun picked all four changes on 18 Dec
after before/after pictures ("all approved").
- Big text: once app text times system text reaches 1.6, the muted view
  link ("Simple view" / "Full view") leaves the pinned controls for the
  end of the page. On phones under 720 dp the picture slot also folds to
  nothing; the full-bleed picture (D63) still shows behind the header and
  heading. Previous, Next and Listen stay pinned and the same size.
  Small phone at 1.75x: Full's meaning went from 1 line above the
  controls to 3, Simple's from 2 to 3; normal screens did not change. A
  long first sentence (2.17) still needs a scroll. `VerseFrame.compact`
  and `VerseFrame.linkAtEnd`. Updates D29 (its smaller picture now only
  applies below 1.6) and D55 (link place).
- Listen: a tap while playing pauses ("Pause", pause icon), a tap while
  paused carries on ("Resume"). Stop stays in the notification and lock
  screen. Updates D47.
- "Continue where you left off · 4.5" moved from Full's Daily verse to the
  top of Full's Read tab, so Daily verse stays about today. Simple reopens
  at the last verse, so its Chapters page has none (it would repeat Back).
- The reading path "Full reading" is now "Every verse" (hi हर श्लोक, bn সব
  শ্লোক), so "Full" means only the view. Chosen over an extra explainer line.

### D69. Shared verse picture: full bleed, 9:16 (18 Dec 2026)
> **Now, partly replaced:** the diya and "Shashwat" sit beside the verse number, not at the bottom, and only 4.25 grows (at most 2096 px) (D110).
Nabarun said on 13 Dec that the shared picture looked basic once posted on
WhatsApp or Facebook. On 18 Dec he saw three options (full bleed, a Status
style 9:16 with a blurred copy, a light paper print) and picked the full
bleed look at 9:16. Updates D60. The picture is now 1080 x 1920 px, so it
fills the phone when someone taps it open in a chat. The verse's own
picture runs edge to edge across the top (380 of 960 logical px) and melts
into the night colour, like the app's pictures (D63); a 1024 px mural is
shown at 1.48x, inside D63's 1.5x cap. Below it: the verse number in
saffron, the Plain meaning (36 px at its biggest), the Sanskrit and the
diya with "Shashwat". Long groups step down in size (meaning 36 to 21 px,
picture band 380 to 270 px) to stay 9:16; on 18 Dec only five groups
(1.26 en, 4.25 en/hi/bn, 13.7 en) still need a slightly taller card, at most
2202 px. Status is not a target: we never ask anyone to post it anywhere,
the share sheet sends it where they choose. `test/share_test.dart` checks
every verse and group in all three languages.

### D70. Bengali digits drawn from Noto Sans Bengali; download resumes its percentage (18 Dec 2026)
Nabarun, 13 Dec: in Bengali the ১ in "১১%" looked like a smaller, different
font. Cause: Hind Siliguri draws ১ short and hooked (Regular and SemiBold),
lower than ২, ৪ and ৮. He approved, 18 Dec, after a now/proposed picture:
the bundled Hind Siliguri files take the ten Bengali digits (U+09E6 to
U+09EF) from Noto Sans Bengali (OFL), scaled to Hind Siliguri's digit
height; every letter is unchanged. This covers every Bengali number in the
app and the share picture. Hindi and English show Western digits and are
unaffected. Rebuild: `tools/fonts/patch_bengali_digits.py`.
Same day, same approval: "Download all audio" counts files already on the
phone as done from the start, so after the app was closed it shows where it
got to instead of 0% (it already skipped those files; only the number was
wrong). A file cut off halfway is fetched again from its start (30 to 60 KB).

### D71. "Simple view" under Listen on every verse screen (18 Dec 2026)
Nabarun opened a verse from Read and found no way to Simple view: it was
only on Daily verse and in Settings ("isn't it more intuitive?"). D44 had
removed the bare "Tt" icon from the verse screen (S9) and kept the
labelled link on Daily verse only. After a short UI/UX and PM review and
before/after pictures, he chose "Yes, every verse screen" (decision card).
- One rule for both views: the view link sits under Listen. Simple has
  "Full view" there; Full's Daily verse and now every Full verse screen
  (from Read, Feelings, Favourites, a passage, Continue) have "Simple
  view". Not on the list pages, not in the header: switching is rare and
  Settings has it too.
- The link opens Simple on the verse on screen, after any swipes; from a
  passage, a feeling or Favourites, Simple keeps that list (as D44 picks).
- On any phone under 720 dp the Full link also moves to the end of the
  page, as at big text (D68): on a 320 x 568 phone at 1x the pinned link
  left no meaning line at all. Simple keeps its link beside Chapters
  there, since that row stays anyway (moving it would gain nothing).
- A swipe that starts on the verse screen's pinned buttons now steps the
  verse, as on Daily verse (D54); the parity test caught the gap.
- Check: test/view_link_every_verse_test.dart. The control-purpose
  allow-list gains one line: the view link shows the same verse on purpose.
- Updates D44 and D55.

### D93. Continuous listening, with a sleep timer (23 Dec 2026)
Now: built for testers in code 43 (his "Yes", 23 Dec, replacing "after
launch"); see the build notes at the end of this entry. The switch is on by
default from the release after code 43 (D98).
Nabarun, 23 Dec, brainstorming for after the public launch. Agreed so far:
- "Listen continuously", a Settings switch, off by default.
- Announced by a first-use tip (D41), with at most 2 tips per launch.
- "Listen to this chapter" on the chapter page, because a Settings switch
  is easy to miss.
- While it plays on, the page and its picture move to the next verse
  without stopping the audio.
- The tanpura keeps playing between verses, with no dead silence; if the
  next verse is slow to download, the tanpura covers the wait.
- A moving progress bar with time played and time left for the whole
  session, in the notification and on the lock screen.
- The Daily verse plays its one verse only (his "yes", 23 Dec).
- With the switch on, Listen stops at the end of the chapter, unless a
  timer is running (his "I agree", 23 Dec).
- "Listen to this chapter" downloads the whole chapter on mobile data too
  (chapter 2 is about 4.8 MB; his "yes", 23 Dec). The Settings switch path
  keeps today's rule: whole chapter on Wi-Fi, the next few verses on mobile
  data unless Advanced allows mobile data (D80).
- The look (his "approved", 23 Dec; pictures in project files
  `play-on/v3-in-button/`): while it plays on, the Listen button has two
  parts. One shows a pause icon with the time left (such as "18 min") and
  the session's progress along its bottom edge. The other, a moon, opens a
  sheet from the bottom, "When should Listen stop?": end of chapter (the
  default), 15, 30 or 60 minutes, as big rows; one tap picks and closes it.
  No extra line above the buttons: this replaces the 19 Dec "Stops after
  this verse" line idea and covers play on with a sleep timer.
Nothing is left open.

Build notes (23 Dec, for code 43):
- Built now for testers (his "Yes" via the project chat, 23 Dec), not after
  launch. The public launch stays on code 42 unless 43 runs cleanly.
- Phone's player during a session (his pick "A", 23 Dec): D92's per-verse
  draggable bar stays; the second line reads "18 min left · Shashwat"
  (Hindi and Bengali alike) instead of "Shashwat · Bhagavad Gita", updated
  once a minute. One verse at a time keeps the app line. Not chosen: one bar
  for the whole chapter.
- The tip shows once, above the Listen button, after a verse was heard to
  the end, while the switch is off, and only where that button plays on
  (never on today's verse in Simple view, which plays one verse).
- Moving to another verse while playing on carries on from there with the
  same timer. A list opened from Feelings or Favourites stops at its end.
- The sleep timer is not remembered after Listen stops.
- Tests: test/listen_continuously_test.dart,
  test/listen_continuously_widget_test.dart, test/media_session_test.dart.

### D94. Every change also goes into the manual (23 Dec 2026, standing rule)
Nabarun, 23 Dec: "each and every change in any decision, any new feature,
must also be logged into the usage guideline". The manual is
`docs/GUIDE.md` with its lessons in `docs/guide/`.
- A PR that changes the app updates the matching lesson in the same PR.
  The docs check fails a PR that changes `lib/` without touching the manual.
- A decision made without code goes into its lesson, or into the "not
  built" page (`docs/guide/owner-4-not-built-and-unchecked.md`), the same
  day it is logged here.
- "Manual check" (`.github/workflows/guide-check.yml`) runs
  `tools/guide/check.py` on PRs touching `lib/`, DECISIONS.md or the manual:
  a file, screen text, saved value or decision with no lesson, or a broken
  link or picture, fails the PR.

### D95. Manual stays exhaustive; the readers' help page is separate (23 Dec 2026)
Nabarun, 23 Dec, on the manual's style: "when it is a manual, it can be more
exhaustive, but when it is a website, it should be more concise because
people don't have so much time. It should be more visual, more intuitive."
- The manual (`docs/GUIDE.md`, `docs/guide/`) stays exhaustive, for him and
  for anyone working on the app.
- A help page for readers, linked from Settings, is a separate, short,
  picture-led page, not the 22 lessons copied over.
- Planned for after launch. Its design is not approved: he sees pictures
  first.

## Pending (not locked)
- On-device build route (how test APKs are built on the PC).

### D72. Keep the 20 dp side margins; make Previous/Next lighter (18 Dec 2026)
On 13 Dec Nabarun asked whether the reading card under the full-bleed
picture (D63) wastes space left and right, and said Previous/Next felt a
few milliseconds slower. He saw 16 dp and 12 dp margins with the card
edge to edge (project files side-margins/) and decided on 18 Dec: keep
the margins as they are, "the margins actually make it look better". D56's
20 dp stays. For speed: the build work per tap was the same before and
after D63; the extra cost was drawing the picture's fades (a layer and up
to four masks) on every frame of a slide. The faded band is now baked
once per verse and size and copied each frame, pixel for pixel the same
picture (goldens moved by at most 1/255). Simple's Next no longer rebuilds
both verses mid-slide (page widgets reused). Guards: `test/perf_test.dart`.
Device timings not measured (no phone profiling from the cloud).

### D73. One row of verse controls, arrows on the picture, bar hides while reading (18 Dec 2026)
On 18 Dec Nabarun found that Full view showed about one line of the verse
on his phone. He steered the fix himself over several rounds of pictures
(symmetric arrows, the app name on top, the chapter name where "Verse"
was, no credit line, the view link back under Listen, no "Read together",
the bar hiding while reading) and agreed each.
- Every verse screen (Simple home, Full's Daily verse, the verse page)
  pins ONE row: a 56 dp square Previous arrow (outlined), Listen in the
  middle (56 dp), a 56 dp square Next arrow (filled saffron, still the
  main button). The arrows carry "Previous"/"Next" as tooltip and
  TalkBack label.
- Two small see-through round arrows sit at the picture's sides: a swipe
  hint that also steps on a tap. They scroll away with the picture, never
  over the text, and are left out where the picture slot folds (D68).
  TalkBack skips them (the row says the same). A swipe works anywhere.
- The view link ("Simple view" / Simple's Chapters and "Full view") stays
  under Listen, as D55/D71; big text or a short phone still moves it to
  the page end (D68, D71). 12 dp less padding under it.
- Full view's bottom bar (Daily verse, Read, Feelings) slides down out of
  the way while the reader scrolls down, and comes back on any scroll up,
  at the top or on a new verse; every Full screen with the bar does the
  same (Daily verse, Read, Feelings, chapter lists, Favourites, verse
  page). With Remove animations it just goes. About 68 dp more text.
  Simple view has no bar. The draft that hid the view link instead was
  dropped (he meant the bar).
- The verse page header shows "Shashwat" (28 px saffron) after Back, no
  date. The orange label above the verse number names the chapter, or the
  list it came from; Simple names the chapter too ("Today's verse" stays).
- No "Translation: Shashwat translation" line under our own meaning (1922
  keeps its credit) and no "Read together: 1.2 to 1.3" line (the heading
  shows the range).
- "Show full verse" tap area raised from 40 to 48 px (D23).
- Checks: test/simple_full_parity_test.dart (arrows alike, Listen between
  them), test/auto_hide_links_test.dart (bar hides and returns, reduced
  motion, picture arrows step), view diff allow-lines for the label and the
  Back-shifted app name. Updates D23, D52, D55, D68 and D71.

### D74. Audio in chapter packs, file list once a day (19 Dec 2026)
A code review (Claude Duet mode, 18 Dec) found that the free Worker's
100,000 requests a day, shared by every reader, would run out after about
71 "Download all audio" taps (1,402 requests each), stopping Listen for
everyone until 5:30 AM IST. Checked against the code and Cloudflare's docs
(limit, reset at midnight UTC, error 1027). Nabarun picked chapter packs on
R2 on 19 Dec, over Play Asset Delivery (audio would ride in the Play upload,
against "audio never bundled", and every audio fix would need a release),
a public bucket (r2.dev is for development and throttled; a custom domain
costs money and R2 reads have no cap) and caching (the Worker counts every
request, cached or not).
- One pack per chapter of each set, `v1/packs/<set>/CC.pack`, 90 in all,
  behind the same Worker and signature; listed in the manifest under
  `packs`. "Download all" takes 36 requests, the chapter fetch after a
  Listen tap 2 (was about 150). The first sound still fetches its own two
  files, so it is as quick as before.
- The app keeps a file from a pack only when its checksum matches the
  manifest; a newer take comes on its own. A missing or broken pack falls
  back to single files. No packs on the server means the old behaviour.
- The manifest is asked for at most once a day (was every app open).
- `tools/r2/build_packs.py` builds and uploads the packs from what is live;
  `upload_audio.py` rebuilds the changed packs after every upload. Worker
  upload limit for a pack: 16 MB. Still free plan only, nothing billable.
- Not solved: anyone can still use up the day's limit on purpose, since
  every request that reaches the Worker very likely counts, signed or not
  (not verified). Accepted for now.
- Checks: test/audio_packs_test.dart, cloudflare/audio-worker/test.mjs.
  Design: docs/architecture/listen.md.

### D75. The same verse of the day for everyone (19 Dec 2026)
Nabarun's pick on 19 Dec (review idea 10): the daily list starts on Gita
Jayanti, 20 Dec 2026, for every phone, so a family sees the same verse on
the same date and can talk about it. Before, each phone counted from its
own first launch (D48). Days are counted on calendar dates in UTC, so a day
when the clocks change (outside India) never repeats or skips an item.
Testers' daily verse moves once when they update. `VerseLibrary.today`,
checked in test/verse_of_the_day_test.dart. Updates D48.

### D76. Simple view opens on today's verse each new day (19 Dec 2026)
Nabarun's call on 19 Dec: the first open of a new day in Simple view shows
today's verse, which is more intuitive; during the day it keeps the
reader's place. Replaces D21's "reopen at the last verse" for Simple view.
Built 19 Dec with D78 after his OK on pictures: a teal "Continue at 4.5"
link right of "Today's verse" (48 dp tall) returns to the verse; it goes
once the reader moves or taps it. An on/off switch under a new Settings >
Advanced waits for its picture (with the download ideas); on by default.
Updates D21 and D55.
Now: the switch is built in Settings > Advanced (D80).

### D77. Bug fixes from the 18 Dec code review (19 Dec 2026)
Nabarun approved "group 1" of the Claude Duet review on 19 Dec: fixes with
no change to any screen (all goldens unchanged).
- A tap on the daily reminder, or its Read button, opens the verse it
  showed: Simple view shows it, Full view's Daily verse moves to it, any
  screen on top closes (H2). The notification carries the verse id.
- Simple view counts a verse read after 8 seconds on it, as Full does
  (H3; D23).
- After a Listen tap the rest of the chapter downloads on Wi-Fi only; on
  mobile data just the next 3 verses (H6). The note saying so and a
  Wi-Fi / mobile data switch wait for his OK on pictures.
- The meaning no longer repeats the speaker in Hindi and Bengali ("अर्जुन
  ने कहा:", "অর্জুন বললেন:"), 59 verses each (M1).
- "Download all" stops when the phone is full or Wi-Fi goes, and counts
  only files it really got (M3, L12). Its Stop button and end message
  wait for pictures.
- A Listen tap while "Getting audio" stops it (M4). The 25 s limit for a
  file starts when its download starts, not while it waits its turn (M5).
- The reminder and lock-screen title use the phone's language when none is
  chosen (M6).
- A new day drops yesterday's steps on Full's Daily verse, even with the
  app left open (M7).
- The wheel's "Now" names the chapter of the last verse read, not the
  daily verse's (M8).
- Unused "coming soon" screen removed (L1); a share that fails says
  "Could not share. Please try again." (L3; text shown in the pictures).
- Checks: test/review_fixes_test.dart, test/speaker_line_test.dart.

### D78. The view switch keeps the verse on screen (19 Dec 2026)
Nabarun's model, OK'd on pictures 19 Dec: switching views only makes the
screen simpler or fuller, never changes the verse.
- Full's Daily verse to Simple: Simple shows that daily item (stepped
  ones too), outside any list. Before, it showed the last verse read.
- Simple to Full: a verse other than today's opens as Full's verse page
  over the Read tab, with the Daily verse / Read / Feelings bar and Read
  marked; Back lands on Read. Today's verse lands on Daily verse.
- Full verse page to Simple: unchanged (D71), same verse and list.
- Settings' Simple / Full choice follows the same rule.
- control_purpose allow-list: "Full view" opens the same verse on purpose.
Tests: test/view_switch_test.dart. Updates D44, D71.

### D79. No dimming while verses slide (19 Dec 2026)
Nabarun's call on 19 Dec, from the speed review: the verses no longer dim
while they slide. The slide and the slight drift back stay, so a swipe still
turns like a page. Each frame of a slide used to draw both verses through
an extra see-through layer; now it draws them straight. "Remove animations"
is unchanged (a jump). His OK on the before/after pictures 19 Dec. Updates D25.

### D80. Review pictures built: downloads, Settings > Advanced, helpline (19 Dec 2026)
Nabarun said OK to every picture of the Claude Duet review on 19 Dec
(D1 to D4, G1 to G3, L10, M9, M10, L6), built together in one PR.
- Download all audio (D1, D2): one line "{language} + Sanskrit, about
  65 MB", then "Wi-Fi only." (or "Wi-Fi or mobile data.") and the space
  used. While it runs: percentage, a progress line, "12 of about 65 MB",
  Pause and Stop. Pause keeps the place with Resume; Stop clears it; files
  already saved stay either way. At the end a short message says all audio
  is on the phone, or how many files could not be fetched (review M3; this
  message was not in the pictures).
- Settings > Advanced (D3): one teal row after Reading path opens a page
  with "Download chapter audio on: Wi-Fi only / Wi-Fi + mobile data"
  (Wi-Fi only by default), "Open on today's verse each day" (D76, on),
  the two Sanskrit switches, Show tips, and Delete downloaded audio.
  Main Settings keeps Download all audio and the space used.
- Mobile data (D4): with Wi-Fi only, a Listen tap on mobile data still gets
  the tapped verse and the next 3 (D77); the first time that happens a
  one-time note says whole chapters wait for Wi-Fi.
- Helpline (G1, review H4): in India (phone region IN, or India's clock)
  the two Tele-MANAS numbers are buttons that open the dialler; elsewhere
  one button opens findahelpline.com. Uses url_launcher (no tracking).
- Welcome (G2): "Not sure? Start with Simple. You can change this any time
  in Settings." as one muted line, not a link or button.
- Chapter page (G3, M11): on the Wisdom path the count reads "69 of 72
  verses", as the chapter list does.
- Promise line (L10): "Reading works offline" (audio needs a download).
- View switch (M10): 48 dp tall, 15 to 17 px text following the text size.
- Speaker label and roman line (M9): grow with the text size up to 1.3x.
- Control outlines (L6): new Palette.outline (dark 4A8288, light 8C826D)
  for button, chip and header edges, at least 3:1 on the ground; dividers
  keep the lighter line.
Updates D62 (Settings order), D76 (switch built), D77 (note and switch).
Tests: test/review_pictures_test.dart, test/settings_all_rows_test.dart,
test/widget_test.dart (both helpline layouts), test/view_switch_test.dart.

### D81. Verses laid on top like pages (19 Dec 2026)
Nabarun asked about a page-fold animation (Apple Books style) and other
"wow" motion; he chose "laid on top" after real previews (19 Dec, "the
other things are ok, start building"). A page fold was not built: it needs
both pages photographed into images as the finger lands (a likely stutter
on the first frame), freezes the text during the fold and fights
swipe-anywhere and chained flicks (D54).
- A swipe or Previous/Next now lays the new verse over the old one like a
  sheet of paper: the verse further right lies on top, slides in flat and
  casts a soft 36 dp shadow on its leading edge (lighter in light mode);
  the verse underneath moves only a quarter of the way and slips back 3%
  in depth. Same in Simple view, Verse of the day and the Full verse
  screen; with "Remove animations" verses move flat as before.
- Speed first (his rule): the verse underneath is clipped where the sheet
  begins and the full-bleed backdrop (D63) paints pages left to right, each
  only up to the next, so nothing is drawn twice. Host drawing time per
  mid-swipe frame went down (Simple 50 to 48 ms, Full 55 to 50 ms; host
  software renderer, phone not measured). Guard in test/perf_test.dart:
  pictures drawn mid-swipe never add up to more than the screen's width
  (an earlier draft drew both full pictures, 38% more drawing).
- Next: words light up with the voice while Listen plays, as a soft
  saffron tint behind the spoken word (his pick over an underline, which
  collides with Bengali and Hindi vowel signs below the letters).
- Correction (19 Dec, his find on code 36): Full view's Verse of the day
  did NOT get it; it still slid its one card out and the next in, leaving
  half the screen empty. Fixed: Verse of the day is now pages like every
  other verse screen (an endless list, same SwipePageEffect and physics).
  test/motion_everywhere_test.dart walks all 11 swiping screens (both
  homes and every way in from test/screen_map_test.dart) in en, hi and bn
  and fails if one does not lay the next verse on top or does not light
  the word Listen reads (D82). Same fix: a Previous/Next tap early in a
  slide was rounded back to the page being left and lost (D54), on every
  verse screen.

### D82. Words light up as Listen reads them (19 Dec 2026)
Nabarun saw a preview on 19 Dec ("the other things are ok, start
building") and picked a full-word highlight over an underline after my
advice: an underline runs into Bengali and Hindi vowel signs below the
letters (ু ূ ৃ, ु ू).
- While Listen reads a verse's meaning, a soft saffron tint sits behind the
  word being spoken and slides to the next word in 120 ms (jumps with
  "Remove animations"); words not read yet are a little softer (66%).
  The word keeps its own colour. Dark page: saffron F5A83A at 34%; light
  page: the same at 42% (a pale amber), never the dark-orange light-theme
  saffron. Text keeps at least 4.5:1 on its tint and the coming words at
  least 4.5:1 on the card, in both themes, over any picture
  (test/spoken_text_test.dart).
- Everywhere a meaning shows: Simple view, Verse of the day, the Full verse
  screen and reading groups (inside the verse being read). Only the Plain
  text in the language being read is marked, whole or with "Arjuna said:"
  left out; another translation (Faithful, 1922) is never marked.
- Timings: one Hugging Face job (A10G, about 1 h, about $1 of his HF credit,
  his pick 19 Dec) timed every word of the 2,103 meaning files (en, hi, bn)
  against the Plain text with Whisper large-v3 (MIT) through stable-ts (MIT):
  tools/audio/word_times/align.py. tools/audio/word_times/build.py keeps
  only verses it trusts (same words in order, starts never backwards,
  confident enough) and writes assets/data/word_times.json, bundled in the
  app (works offline, no requests). Each entry carries the audio file's
  size: a re-rendered file has another size and is then read with no mark
  until it is timed again.
- Cost while playing: the backend reports its position every 40 ms; the
  meaning text rebuilds only when the word changes (a few times a second)
  and nothing else on the screen does.

### D83. Speaker on its own line in Simple view too, with a colon; small review fixes (19 Dec 2026)
Nabarun said yes to the pictures on 19 Dec and added "a colon after Krishna
said". Simple view now shows the speaker as Full does: a small saffron line
above the meaning ("Krishna said:", "श्रीकृष्ण ने कहा:", "শ্রীকৃষ্ণ বললেন:"),
and the meaning no longer starts with it. Both views have the colon. Same 60
verses (where a new speaker starts). Updates D55 and D77 (M1).
Same PR, approved as parked review items:
- L5: with the app left open past midnight, the date and the day's verse
  change a few seconds after 12:00 AM (a timer; off while the app is away).
- L7: reminders read the phone's time zone again when they are planned
  (each open and resume), so after travel they follow the new zone.
- L11: making a theme no longer flips the colour palette; the app root
  chooses it in one place. No visible change (goldens unchanged).
- M13: "Later" on the update banner now stays after a light/dark switch.
  The "double gap" in the review did not show in pictures (the screen under
  the banner already drops the status-bar space), so nothing changed there.
  The banner now spans the full width on tablets.
Tests: test/widget_test.dart (midnight), test/update_banner_test.dart.

### D85. Verse search on the Chapters page (19 Dec 2026)
Nabarun said yes to the pictures on 19 Dec ("sure"), on the condition of
D86. One search box sits under the "Chapters" title, the page Simple and
Full share (D65), so both views have it, the same size and place; no new
button or tab. Typing replaces the page below the box with matching
verses; clearing (×) brings back Continue, the path switch, Favourites
and the chapters.
- Finds a verse number (2.47, ২.৪৭, 2 47; a verse inside a group gives its
  group), or a word at the start of a word ("anger" skips "dangerous",
  "রাগ" skips "অনুরাগ"), from two letters on.
- Looks in the Plain meaning of the reader's language first, then English,
  the Sanskrit in every script (marks optional: karma, kāma) and the word
  meanings. Every verse, whatever the reading path.
- Each result: verse number, the meaning around the match with the word
  tinted saffron (as D82), and the chapter name. A tap opens the verse in
  the view the reader is in, Next carrying on along the path (D44, D46).
- Topics ("worry", "grief") stay with the Feelings tab; no topic tags.
Offline, no new data file. Code: lib/search/verse_search.dart; tests
test/search_test.dart, test/search_perf_test.dart, screen map entries.

### D86. Performance over features (19 Dec 2026, standing rule)
Nabarun, 19 Dec: "Performance matters over feature." A feature must never
make the app feel slower; do whatever it takes to keep it fast (indexes,
work done ahead, work split between frames), and if it cannot be made
fast, drop the feature. Every feature that does work while the reader
waits gets a timing test with a budget in the test suite.
For search (D85): the index for the reader's language is built when the
Chapters page opens, ten verses at a time between frames; a search before
it is done builds it at once. Measured on the test machine (19 Dec): each
slice about 0.3 ms (9 in 10), longest under 1 ms, the whole build about
20 ms; the slowest key press about 1 ms. test/search_perf_test.dart fails
if 9 in 10 slices pass 2 ms, any slice passes a 16 ms frame, or a key
press passes 4 ms. Phone timings: not measured (no device here).

### D87. Back goes home, and the robot checks Back and dead taps (19 Dec 2026)
Nabarun, 19 Dec: "from chapters list .. doing a back closes the app ...
why cant it just go to home screen instead?" Full view's Read tab (the
chapter list) and Feelings tab were home tabs, so the phone's Back left
the app (the old DESIGN.md rule "Full home does not step back through
tabs"). Now Back on Read or Feelings goes to Verse of the day; only Simple
home and Verse of the day leave the app. test/back_navigation_test.dart
checks what the app tells Android (SystemNavigator.setFrameworkHandlesBack),
the way the phone decides, in both views.
He also asked why no walkthrough caught it: the D53 robot pressed the phone
Back only on screens without a back arrow, and accepted a tap that changed
nothing. The robot now presses the phone Back on every screen and tab
(fails on "Back closes the app" and wrong landings) and fails on "does
nothing" (a tap that changes nothing on screen or in the saved state;
Listen without audio, the tab already open and an option already chosen
excepted). The emulator run adds an Android 16 phone (API 36, as his
phones) and presses the real Back and the "Read the full passage" link on
the installed app with adb (tools/emulator_test.sh step 4).
The link itself worked (1.32 moves to 1.31 on the phone too), but only the
words changed, so it looked dead. His pick (card, 19 Dec): in Simple view
"Read the full passage" now slides back to the passage's first verse the
way Previous does (starts on the verse after it and slides left); with
Remove animations it jumps. test/passage_slide_test.dart. He approved PR
87 and this in chat ("Approved everything").

### D88. The app never picks a verse that can hurt on its own (22 Dec 2026)
Approved by Nabarun in chat on 22 Dec ("approved"), from the approval sheet
of 27 replacements. Nabarun, 22 Dec: 2.3 under Tired and 16.21 under Angry
"can hurt someone on a hard day.... search for more such issues across all
the verses." This replaces the 19 Dec advice to keep 16.21.
The text stays complete and the translations stay as they are; only the
app's own picks change (Feelings, the daily verse and so the reminder).
- Checked: the English Plain meaning of all 700 verses; Hindi and Bengali for
  every flagged verse and replacement, plus a word search (hell, death, sin,
  enemy, war, grief and similar) over the other picked verses.
- Feelings: Tired 2.3, 6.5 to 2.40, 9.26. Angry 2.62, 16.21 to 5.23, 6.26.
  Grieving 2.13, 2.27 to 2.12, 9.18. Hurt 2.14, 6.9 to 5.29, 9.22. Lost
  6.6 to 6.40.
- Daily verse, swapped in place so other days keep their verse: 2.11 to
  18.62, 2.19 to 15.12, 2.27 to 6.27, 2.31 to 6.9, 2.38 to 13.15, 2.49 to
  12.12, 3.30 to 10.39, 3.35 to 5.25, 4.13 to 6.31, 4.40 to 5.24, 5.18 to
  13.27, 8.5 to 8.14, 8.6 to 8.22, 11.32 to 13.17, 11.33 to 13.33, 16.21
  to 17.16, 18.48 to 18.26, 18.58 to 18.57.
- test/gentle_picks_test.dart fails if a listed verse is picked again.

### D89. Privacy policy inside the app (22 Dec 2026)
Approved by Nabarun on 22 Dec (card in chat), pictures and text.
Google Play's User Data policy asks every app for a privacy policy link in
Play Console "and a privacy policy link or text within the app itself",
also when the app collects nothing
(support.google.com/googleplay/android-developer/answer/10144311, read
22 Dec 2026). The app had none.
- A "Privacy policy" row in Settings, last, under "About the texts", same
  row style. It opens the full text in English, Hindi or Bengali, bundled,
  so it works offline and needs no web address in the app.
- The text covers Listen (our server on Cloudflare, which receives the IP
  address), the Google Play update check, helplines, sharing, the reminder
  and what stays on the phone. No analytics, no tracking, as promised.
- `store/privacy-policy.md` is the text for the hosted page. A test keeps
  the English in the app the same, so change both together.
- "About the texts" gains one line under "Faithful and Plain": where to
  write about a mistake (the app's email), because the translation is still
  a draft under review.
- The email and findahelpline.com are links (teal, underlined; Nabarun, 22
  Dec: "the email is not hyperlinked"). A tap opens the mail app or the
  browser; with neither on the phone, the address is copied and a line says so.

### D90. The phone's Listen player must be proven on a release build (22 Dec 2026)
Nabarun found on 22 Dec that Listen played on after Home, but the
notification shade and lock screen showed no player, so it could not be
stopped from there. D47 had promised both.
- Cause: release builds drop icons that no code visibly uses. audio_service
  finds its Pause, Play and Stop icons by name, so they were dropped (code
  38's bundle has none of the three; earlier codes not checked). From
  Android 13 a Stop button without an icon makes Android refuse the player
  update, audio_service reports that only on a side channel, and Listen
  plays on with no controls. Debug builds keep the icons, so no test saw it.
- Fix: `res/raw/keep.xml` keeps `audio_service_*`; a refused player is now
  written to the phone's log. A second after Listen ends, the app clears the
  player again: on a busy Android 13 emulator one stayed after Stop.
- Proof, 22 Dec, release build on Android 13 and 16 emulators: without the
  icons no player anywhere, notifications on or off, and the log says "You
  must specify an icon resource id". With them, Pause, Play and Stop work
  in the shade and on the lock screen, also with notifications off.
- Checks: a test on every app PR (test/media_session_test.dart); the Play
  bundle build stops if an icon is missing (tools/check_player_icons.py);
  every emulator run presses Pause, Play and Stop in the shade and on the
  lock screen of a release build, on Android 13 and 16, with notifications
  off and on (tools/player_test.sh; suite "player" runs only that).

### D91. The phone's Listen player looks like Shashwat (22 Dec 2026)
Nabarun on 22 Dec, on seeing the first working player: "It should show
Shashwat", then asked for the app's logo, taken from one place so a later
logo change carries over, and for the verse's picture. Updates D47.
- The line under the verse reads "Shashwat · Bhagavad Gita" (hi शाश्वत ·
  भगवद्गीता, bn শাশ্বত · ভগবদ্গীতা), sent as the artist, which is what
  phones show beside the title.
- The headphones icon is now the app's diya. Android allows only a one
  colour shape there, so `tools/icon/render_icons.js` cuts it out of the
  launcher icon's own drawing, for the player and the daily reminder (which
  had a separate, simpler diya). New logo: change `tools/icon/*.svg`, run
  the script. test/logo_test.dart fails if that was forgotten. Samsung's
  player shows no app icon, for Spotify either (his screenshot, 22 Dec),
  so there the name in the text does the work.
- The verse's own picture, the same as on its page, fills the player. It is
  copied to the cache when the verse starts playing, after the sound and
  controls, so it never delays Listen (D86).

### D92. The phone's Listen player: a moving bar, Previous and Next (23 Dec 2026)
Nabarun on 23 Dec, with code 40 on his phone: the bar in the notification
does not move. He wants to see how much has played and how much is left.
Updates D47.
- Cause: the app never told Android how long a verse is, where Listen is in
  it, or that it can jump.
- One bar covers the whole verse: Sanskrit, the short pause and the
  meaning. On a page of several verses each verse has its own bar, like its
  own title. Dragging jumps anywhere in the verse, playing or paused.
- The length is read from the audio files' own first and last page
  (`lib/audio/opus_length.dart`), a few milliseconds before the first
  sound. The app then reports the position only when something changes;
  Android moves the bar by itself, so nothing extra runs (D86).
- If a length can't be read, the player shows no times rather than wrong
  ones.
- Later, a longer session (play on, on hold) can report its own total
  through the same `verseLength`, `versePosition` and `seek`.
- Buttons are Previous, Play/Pause and Next, the places Android sets for
  them; no Stop (Nabarun: "Play/pause is all that we need"). Paused, the
  player can be swiped away. A headset's own Stop still works.
- Next plays the next verse, also when it is on another page: the app's page
  turns with it, so it shows the verse being read when the reader comes back.
  Previous starts the verse again; within its first 3 seconds it goes to the
  verse before. At either end of a list that button is not shown. A page
  that ends by itself still ends Listen (playing on is on hold).
- The title adds the chapter's name, as on the verse page: "Verse 4.25 ·
  Knowledge and Action". Single verses have no names. "Shashwat · Bhagavad
  Gita" stays on its own line. Whether a long title scrolls is up to the
  phone.
- On Google's own Android 13 and 16 a long title does not scroll; it is cut:
  "Verse 11.33 · The Vision of the Cosmi…". Nabarun saw this in a video and
  approved the chapter's name all the same (23 Dec).
- Two updates sent to the phone's player close together could arrive in the
  wrong order and lose the verse's length, so they are spaced 300 ms apart.
- Calls: Listen pauses when Android says the ringing or the call has taken
  the sound, and carries on after. A phone that rings without sound takes
  nothing, so Listen plays until the call is answered (seen on Android 13
  and 16 test phones).
- Headphones out or a call in the half second between two verses: before
  code 42 only the background paused and the voice read on (found on the
  Android 13 test phone, 23 Dec). The app now holds both itself. After headphones out, Listen stays paused until the reader taps,
  also when a call ends later.
- Headphones out right after a phone call: twice on 23 Dec a sound stayed
  on (Android 13 on code 41, Android 16 on PR 97). Cause not found: 98
  repeats on test phones all fell silent, and so do both sounds in every
  order of call, call end and headphones out on the real player code with a
  simulated phone (`test/phone_order_test.dart`). For the release after code
  42 the app also stops a voice that starts by itself while held, and the
  player check logs both sounds, so a next failure names its cause.
- Next or Pause on the lock screen can need a second press: Android 16 holds
  back presses it takes for accidental touches. On the test phone 8 of 24
  presses of Next and 3 of 8 of Pause never reached the app; with that guard
  off, all 32 did. The app can't change it. How often it happens with a real
  finger is not verified. The player check turns the guard off.
- Why the tests missed it: they pressed only the buttons we had listed, and
  nobody compared the player with what any audio player does. Our own
  pictures of it had no moving bar either.
- Checks: test/media_session_test.dart; on Android 13 and 16,
  tools/player_test.sh now fails if the bar has no length, stands still or
  can't be dragged, and tests the headset and Bluetooth buttons, a call,
  headphones pulled out, the next verse's bar and name, and swiping the app
  away.

### D96. The "Download all audio" bar shows what is done (23 Dec 2026)
The done part was saffron and the part still to come solid teal, so at 2%
the bar looked almost full. Found while writing the manual; Nabarun approved
the new look from a before/after pair (23 Dec, "yes").
- Done is solid teal and the rest pale teal (20%), as on the Listen button's
  line (D47). Same place and size; nothing else on Settings changes.
- Check: test/download_bar_test.dart measures the contrast between the done
  part, the rest and the page, in light and dark. The colours came from the
  theme's defaults and no approved picture shows a download running, which is
  why no test had caught it.

### D97. A call doesn't cost Listen Android's protection (23 Dec 2026)
Chosen by the coordinator after Nabarun asked for more bug fixes (23 Dec); no
screen changes, and it is easy to undo.
- The fault: when a call or another app borrowed the sound, audio_service gave
  up its foreground service, as at any pause. Android 12 and later don't let
  an app in the background take it back without a tap. Up to Android 16 a
  phone short of memory could then stop Listen. Android 17 silences any app
  without it (https://developer.android.com/about/versions/17/changes/bg-audio).
- Shown on an Android 17 test phone (run 51315543277): after the call the old
  app's player said "playing" while Android's log said "background playback
  muted"; with the fix Android listed the sound as playing, with no such line.
- The fix: while a call or another app only borrows the sound, the service is
  kept, for up to 10 minutes (Google's own limit for a passing pause). Pause,
  headphones out and Stop give it up as before.
- What people may notice: a paused player may not swipe away during a call.
  Pictures during a call are the same as before on Android 13 and 17; the
  swipe itself was not tested.
- Calls longer than 10 minutes, tested 23 Dec (run 51455085814, one 12-minute
  call on an Android 17 test phone): no silent playing. Listen stayed paused
  after the call, the player showed it as paused, and Play brought the sound
  back. So the app was left as it is. In the same test, keeping the
  protection for the whole call made Listen start again by itself, with sound;
  not used, because Google's limit is 10 minutes. Not tested: a call that ends
  just after the 10 minutes, whether Listen starts by itself when the app is
  opened later, and real phones.
- How: audio_service has one setting for all pauses. `KeepPlayer.kt` changes
  it just before each pause, with no copy of the library; pubspec.yaml pins
  the version. When audio_service can do this itself, drop the file (it says
  what else goes).
- Checks: test/media_session_test.dart (order, Pause and headphones during a
  call, the 10 minutes); tools/player_test.sh asks Android itself during and
  after a call, now on Android 17 too.

### D98. "Listen continuously" is on by default (23 Dec 2026)
Now: anyone's earlier choice is reset once, to on (D99).
Nabarun, 23 Dec, after code 43 on his phone: "I somehow feel this is a killer
feature, and it should stay on by default." For the next release.
- On for new installs and for anyone who never set the switch. Anyone who set
  it, on or off, keeps their choice. The switch stays in Settings.
- The one-time tip now says "Listen plays on, verse after verse, to the end of
  the chapter. You can turn this off in Settings." (hi, bn alike). It shows
  once, after a verse was heard to the end, to readers who never set the
  switch. It has a new name inside the app, so readers who saw the old
  "Turn it on" tip see the new one once. Pictures for his OK:
  project files play-on/default-on/.
- Mobile data: a Listen tap fetches the verse, then the next 3 verses, unless
  "Wi-Fi + mobile data" is allowed under Advanced; then the whole chapter.
  Found while checking this: since the chapter packs (D74) those next 3
  verses came as both whole chapter packs (about 1.3 to 1.8 MB a chapter,
  measured on the emulator for chapters 12, 14 and 15); fixed to single files
  (test/review_fixes_test.dart). "Listen to this chapter" still fetches the
  whole chapter on mobile data, as agreed in D93.
- Unchanged: the Daily verse plays one verse; lists stop at their end.
  Now: the Daily verse plays on for 5 minutes (D101).

### D99. "Listen continuously" is switched on once for everyone (24 Dec 2026)
Nabarun, 24 Dec, on the coordinator's question whether testers who had
switched it off should get it back on: "add the reset". Replaces D98's "a
reader who set it keeps their choice" for the first open of the new version.
- The first time the version after code 44 opens, the saved switch is cleared,
  so it reads as on, and `listen_on_reset` is saved so this never runs again.
  New installs save it too. Any choice made after that is kept.
- The tip "You can turn this off in Settings" then shows once to those readers,
  as to anyone who has not set the switch since.
- Checks: test/listen_continuously_widget_test.dart (a code 43 reader with the
  switch off gets it on; off again survives restarts; a new install never
  resets later). The emulator suites save `listen_on_reset` so their own
  choice of the switch holds.
- Same PR, a bug seen once by the release probe: midnight passing while Listen
  played in Simple view made the page and Back show the new day's verse while
  the old one still sounded. Simple view now stays on its day until Listen
  ends, then moves to the new day (test/view_switch_test.dart).

### D100. The page follows the word being read (24 Dec 2026)
Nabarun found on code 45 that when a meaning is longer than the screen, the
words went on lighting up (D82) below the visible part and the page never
moved: "How do I see it?" Checked on main: at his phone's size, 1.26 to 1.30
in Bengali in Full view, 23 of 71 words were read off screen; the same in both
views and all three languages, worse at bigger text.
- Once the line being read is past the middle of the page (55% down), the page
  moves up with the voice about one line at a time, each move taking 1.4 s and
  starting and ending softly, with rest in between. It stops when the end of
  the meaning is in view. With "Remove animations" it goes there at once.
- The first version moved a third of the page in 450 ms every few lines.
  Nabarun on its video, 25 Dec: "It jerks a lot. Can you make it better,
  maybe?" On 1.26 to 1.30 in Bengali its top speed was 1,855 dp a second; now
  60. A move asked for during another carries on at its speed, so there is no
  kink, and the page moves by whole screen pixels, so letters keep their shape.
- LOCKED by Nabarun on the second video, 25 Dec: "This smoother scrolling is
  much better. Let's lock it." The timings and the 55% change only with his OK
  (test/follow_spoken_test.dart holds them).
- The reader's hand wins: nothing moves while a finger is on the page or for 2
  seconds after a scroll by hand, and then the page stays where the reader put
  it until the word being read is on the screen again, the next meaning
  starts, or they resume or start Listen. No new button.
- Same on every verse screen, both views: it sits in the page's shared scroll
  (lib/widgets/follow_spoken.dart, used by scroll_fade.dart). Sizes, layout and
  Full view's bar are unchanged.
- It follows the lit word, so it does nothing where no word is lit: during the
  Sanskrit and on another translation (Faithful, 1922).
- Speed (D86): a few sums per word; a move is a plain scroll and rebuilds
  neither the page nor the meaning.
- Checks: test/follow_spoken_test.dart reads every word of long passages at the
  voice's own pace and measures that it is on screen (18 of 18 failed before);
  also top speed and sudden changes of speed, hand scrolling, a resting finger,
  resume, screen off, the next page. Not measured on a real phone.

### D101. The daily verse plays on for 5 minutes (24 Dec 2026)
Nabarun, 24 Dec: testers open on the Daily verse and never meet continuous
listening, so it should play on there too, with a timer instead of "end of the
chapter"; 5 minutes as the default ("I'm okay with 5 minutes"). Replaces D93's
"the Daily verse plays one verse only".
- With "Listen continuously" on, Listen on the Daily verse (Full view) and on
  today's verse (Simple view) plays on with a 5 minute timer
  (`ListenController.dailyTimer`, one value to change). It plays what Next
  shows: the daily list in Full view (it can jump chapters), the reading path
  in Simple view. The verse playing when time is up finishes.
- Same split Listen button and moon. The moon there offers 5, 10, 15, 30
  minutes and 1 hour, no "end of the chapter"; the chapter sheet is unchanged.
- One tanpura through the whole session, also while the next verse (in
  another chapter) is still downloading; the next 3 verses are fetched ahead
  as single files, never whole chapter packs.
- Switch off: one verse, as before.
- Tip and Settings line no longer say "to the end of the chapter" only.
- Checks: test/listen_continuously_test.dart (crosses into chapter 3 through a
  slow download with one tanpura, never stopped between verses; the timer
  starts at 5 minutes).

### D102. Listen never leaves the reader behind (24 Dec 2026)
Nabarun, 24 Dec, after the highlight ran off the screen (D100), asked whether
anything similar should be checked before the build. The check reproduced four
faults on code 45; fixing them for this release was the coordinator's call,
within the "real faults only" scope he had set.
- Connection lost while Listen plays on: pages flipped about once a second
  with no voice, were marked read, and the place was lost (with a timer, to
  18.78). Now Listen waits on its verse, tries again every 3 seconds, and the
  tanpura covers the wait. After 1 minute without a connection it ends there,
  on that verse, with the "Connect once" note. A pause doesn't count towards
  the minute. A verse the server doesn't have (404) is still passed over.
- Paused stays paused: moving to another verse in the app while paused no
  longer starts the voice; Resume reads the new verse. Next and Previous on
  the phone's player still play at once.
- "Listen continuously" switched off while it plays: ends after the verse
  playing. "Listen to this chapter" is its own choice and plays on.
- A verse page opened over the one being read (a passage) stops Listen, as
  every other pick of a verse does.
- No new look or wording. Tests: test/listen_keeps_place_test.dart, which
  asks what is heard, shown and marked read, on the Daily verse (D101) too. Not verified on a real phone.
- Left for later, as it changes the look: in Simple view a message at the
  bottom covers the Listen row while it shows.

### D103. Every Bengali verse lights up (25 Dec 2026)
D82 left 13 Bengali verses without word timings (2.45, 3.1, 4.31, 5.22, 6.1,
8.9, 10.29, 10.37, 11.25, 11.37, 12.15, 15.2, 17.8): Whisper lost its place in
them, and build.py rightly refused its times. That was said in one line on
19 Dec and never followed up; Nabarun, 25 Dec: "Why are you telling me this so
late? What is it waiting on?" Nothing was. They are now timed:
- tools/audio/word_times/second_pass.py uses a Bengali recogniser
  (arijitx/wav2vec2-xls-r-300m-bengali, Apache 2.0) on a plain CPU, at no cost.
  A word whose start falls in a silence moves to where the voice comes back.
- Checked: on 30 Bengali verses that already had times, the two methods are
  0.04 s apart at the median (567 words, 90% within 0.31 s). In all 13, the
  voice comes back after each pause within 0.25 s of a word's start. Not
  checked by ear.
- Now 701 of 701 in each language, and test/spoken_text_test.dart fails if any
  verse is without times. The other verses' times are unchanged.
- Working rule: anything left out of a batch goes into docs/STATUS.md as open
  work with its reason, not only into a message.

### D104. Listen can leave the Sanskrit out (25 Dec 2026)
Nabarun, 25 Dec: "There can be users who would just like to listen to the
meaning in whatever language they have selected, right?" He agreed to a third
choice in the setting that is already there, not a new switch.
- Settings, Sanskrit reading: Spoken (still the default), Chanted, **Off,
  meaning only**. Same in both views. The Sanskrit text stays on the page.
- Listen then reads only the meaning, everywhere: a verse, a passage, a whole
  chapter, the daily verse. On a passage the usual 0.5 s stays between verses.
- Playing on from page to page there is 1 second between two meanings, while
  the page turns. With Sanskrit, the change of voice did that job.
- No Sanskrit is downloaded: not on a tap, not for the chapter, not by
  "Download all", whose line and size then leave it out. Sanskrit already on
  the phone stays, so switching back works offline.
- Changing the setting stops Listen, as before, and now also stops fetching
  the old choice. A running "Download all" goes on with the new choice; a
  paused one goes back to its first line, as its percentage counted other files.
- Tests: test/listen_meaning_only_test.dart. Not verified on a real phone.

### D105. The header stays readable while the page scrolls (25 Dec 2026)
Seen on a test phone while checking D100: as a long verse moves up, the
picture slid behind "Shashwat" and the date with nothing between them, and
the title fell to 2.7:1 contrast in dark mode. It could happen before with a
scroll by hand; since D100 every long verse scrolls there by itself.
- The soft ground behind the header and verse heading (D63) used to shrink
  away with the heading. It now never gets shorter than the fixed header.
- At rest nothing changes: the pictures in test/goldens are the same.
- **Now:** the band turns see-through once the heading is gone (D106).
- Cost: one plain gradient while the page is scrolled, which was already
  drawn at rest; no new widget, layer or picture (test/perf_test.dart).
- test/header_over_picture_test.dart measures the title against what is
  behind it, 12 dp at a time, on Simple, Full's Daily verse and the verse
  screen, light and dark: at least 4.5:1 everywhere.

### D106. A see-through band behind the header while scrolling (25 Dec 2026)
Nabarun on D105, 25 Dec: "do we really need to make that gradient so dark or
so light ... cant we make it bit transparent to be able to see the image as
well". Once the verse heading has scrolled away:
- the band behind the header thins from 88% to 60% in dark and 93% to 65% in
  light, and its bottom edge fades out over about twice the length;
- a soft pool of ground stays behind the name and date only, so they keep
  their contrast. It melts away to the right and has no outline.
- Measured once on 182 pictures Simple view shows, at eight scroll places,
  light and dark: name and date at least 4.6:1 (5.1:1 in dark). Thinner than
  this fell below 4.5:1 on some pictures, more often in light.
- At rest nothing changes. Cost: one more plain gradient while scrolled, no
  layer. test/header_over_picture_test.dart checks name and date every 6 dp.

### D107. Re-recorded audio reaches phones that already have it (25 Dec 2026)
Now: the order below is replaced by D112; new recordings never take the
place of the ones older app versions use.
Nabarun, 25 Dec, before the new Bengali recordings: "Suppose I have already
downloaded all the audio on my phone ... The application will never know if
it needs to be refreshing those audios". The app did compare checksums with
the server's list, but only when Listen was tapped. Now:
- When the app opens, or a new list arrives, files saved on the phone whose
  checksum differs from the list are replaced quietly, on Wi-Fi only unless
  the reader allowed mobile data (D80). Files never saved are not fetched. A
  chapter pack is used only when at least half of it changed.
- No date, version or one-time push: whatever changed since a file was saved
  is found, for this re-recording and every later one. On mobile data a
  Listen tap still gets the new take of that verse and the next 3.
- When the new take can't be fetched (offline, or not there within 5 s), the
  old one plays. Before, a changed verse did not play at all offline.
- A phone whose list is from before an upload (up to a day old) refused every
  new file as damaged. It now asks for the list again, at most once a minute,
  and accepts the file if the new list agrees.
- Word timings can hold two takes of a verse (`bn` and `bn+` in
  word_times.json), so words light up with the old file and the new one.
- Order for the Bengali re-recording: this app update first, then the
  upload, so few phones meet the new files with the old app.
- Cost: one pass over the saved list when the app opens, no screen waits for
  it. test/audio_refresh_test.dart. Not verified on a real phone.

### D108. The Bengali meanings recorded again (25 Dec 2026)
Nabarun, 25 Dec: Bengali ran past commas (1.26 "ভাই, ছেলে") and full stops
ended on a rise. Rule (his): every comma gets a pause; at a full stop the voice
falls or stays level. He approved samples of 1.26, 5.8, 6.27, 7.10, 8.16 and
18.28 ("perfect in the new"; তেজস্বী must be "tejosshi") and a limit of $8,
raised to $10 the same day.
- All 701 made again with IndicF5 in his voice, from a clip that ends on a
  fall, with extra time for each comma. Every try is checked for pauses, pitch
  at full stops, dropped or added "o", e/ae, open and closed o, r/ড়, swallowed
  words, pitch, speed, his voice and loudness. The best of up to 115 is kept; 122
  verses join the best phrases of several tries.
- Result: 693 of 701 pass every check. Eight have one doubtful word: ড়
  close to র in 10.30, 13.20, 17.5 and 18.27, ঢ় close to র in 14.15; ধ্বংস in
  3.24 and বড় in 6.46 a little closed; ত্যাগী in 18.11.
- More of his finds the same day (2.16 দেখেন, 2.13 তেমনি), so every word's first
  vowel now has a rule, not only the ones known to go wrong. His rules:
  দেখেন "dyakhen"; দেখে "dyakhe" when it means sees, "dekhe" when it means having
  seen; তেমনি "tyamoni"; করে, বলে, ধরে, পড়ে open ("kawre") for does, closed
  ("kore") for having done; গেছে "gyachhe"; দেওয়া, নেওয়া "deoa", "neoa"; একই
  "aek ee"; এঁটো "aento". 150 verses were recorded again for these. The rules
  sit by place in the verse in `tools/audio/bengali/vowels.json`.
- Vowels must be short: he heard "kaaawre" in 13.29 and "jwooolchho" in 11.24.
  The open "o" of করে is about 70 ms in most verses; in 13.29 it was 155.
  `tools/audio/bengali/length.py` measures this for the "does" verbs and for
  জ্বল words, and takes whole pitch periods out of a long vowel, so nothing is
  recorded again. 78 verses were shortened this way, free.
- Spoken spellings go to the voice only, never to the text: বশে was said like
  বসে (sitting) and needed several spellings (tools/audio/bengali/spell.py).
- Evenness, old and new: pitch 146 and 154 Hz (spread 5.9 and 5.6), speed 12.1
  and 12.5 letters a second, match with his own clips 0.98. Loudness gate
  passed by all 701.
- Word timings were measured on the same finished files, and sit beside the
  old ones as `bn+` (D107). The timings file grows from 211 to 272 KB.
- Order: replaced by D112. Only code 50 and later play these recordings.
- Cost: about $9.50 on Hugging Face, from the running times.
- His voice clip is not in this public repository.

### D109. A real layout for 10 and 11-inch tablets, in the release after code 49 (25 Dec 2026)
Nabarun, 25 Dec, on the 10-inch pictures: "it is looking like this app was only
made for a mobile ... We need to be able to utilize the whole screen." He
suggested the picture on one half and the text on the other. After the
mock-ups in `design/tablet/`: "Sure, whatever you feel good about ... push it
to the next release, but please keep in mind: don't forget this."
Agreed design (built 25 Dec, see below):
- Sideways, when the app's window is at least 840 dp wide and tall enough: the
  picture fills the left side, the verse is on the right in larger text, with
  the full Sanskrit open. Previous, Listen and Next stay pinned under it.
- Full view's bottom bar moves to the left edge there.
- Chapters: the list on the left, the chosen chapter's verses on the right.
  Feelings the same way.
- Upright: the picture across the full width, one wide column of text below.
- Phones, and 7-inch tablets held upright, stay exactly as they are.
- Decided by the window's width, never by "is it a tablet" (Google's guidance).
- Pictures stay within 1.5x (D63): their top is softly extended upwards. About
  six of the 108 need their own framing (5.10, 5.18, 7.16, 17.3, 18.37, 18.78);
  the chapter murals are still to be checked.
- Replaces the 600 dp column of D27 on wide screens. The 10-inch
  Play Store pictures are taken again after it.

Built 25 Dec, with these details:
- `ScreenShape` (`lib/widgets/screen_shape.dart`): up to 600 dp wide, or under
  540 dp high, is the phone layout; from 840 dp wide and wider than tall is
  sideways; anything else is upright. It follows the window, so split screen
  gets the layout that fits. Turning the tablet keeps the verse and the page.
- Sideways, a swipe on the picture turns the verse too, and the arrows sit at
  its sides. Settings and Welcome use two columns.
- Sanskrit is always open on tablets, so "Show full verse" and its switch
  in Advanced are not shown there.
- All 108 cards and 90 murals were looked at; those whose subject is not in the
  middle have their own position in `lib/data/picture_crops.dart`.
- The murals are now their 1408 x 704 originals (they were 1024 x 512), so they
  stay sharp on a tablet. The app grows by about 3.8 MB. Phones draw them at
  the same size as before.

### D110. A shared verse carries a link to the app (25 Dec 2026)
Nabarun asked on 25 Dec whether sharing needed a redesign. Answer: no, the
picture stays; two small changes, shown as now/proposed pictures, and he
said "yes, all good". He then asked for both in code 49.
- **The message** sent with the picture was only "Bhagavad Gita 2.47", so
  someone who liked it could not find the app. It now adds "Read it in the
  Shashwat app:" in the reader's language and the plain Google Play link. No
  campaign tag or referrer: we do not track. No "free" line (his 12 Dec call).
- **The diya and "Shashwat"** move from the bottom of the picture to the
  verse number's row, so an app that trims the tall picture to 4:5 in its
  preview keeps the name. The room saved lets the longest groups use slightly
  larger text: only 4.25 to 4.30 still grows past 9:16 (at most 2096 px).
- Not verified on a real phone: how WhatsApp and Facebook trim the picture.
  Facebook asks apps not to pre-fill captions, so the link may show only in chats.
- `shareCaption` in `lib/share/share_card.dart`; `test/share_test.dart`
  checks the message in all three languages, and that the name stays inside
  the middle 4:5 on every verse and group.

### D111. Listen after the sleep timer goes on to the next verse (25 Dec 2026)
Nabarun's find on code 48: the timer ran out, the verse playing finished, the
button went back to Listen, and a tap on it read that same verse again. He
expected the next one; he agreed ("yes, go ahead") to the rules below.
- The sleep timer stopped Listen after a finished verse, and the reader taps
  Listen on that same verse: Listen plays the next verse (the next one on a
  page of linked verses, else the page Next shows, turning the screen), with
  the same timer length again; on the Daily verse its own 5 minutes (D101) or
  the time picked there.
- The verse on screen plays as before when the reader moved to another page
  (even back again), left the screen, stopped Listen mid-verse, when nothing
  comes after (last verse of the Gita, end of a list), or with "Listen
  continuously" off (one verse each tap).
- In-app Listen button only. After the timer the phone's player leaves the
  shade and lock screen (D90), so there is no Play there; a headset Play then
  is not handled and not verified (owner-4).
- Checks: test/listen_continuously_test.dart (reproduced the code 48 repeat
  first; next verse, fresh timer, chapter end, last verse, list end, moved
  away and back, switch off, stopped by hand, linked verses) and
  test/listen_follows_verse_test.dart (Simple and Full on screen).

### D112. Every app version keeps its own recordings (25 Dec 2026)
The plan was to upload the new Bengali recordings once most people had code 49.
Nabarun: "a very incorrect way of dealing with this whole product release. How
would I know how many people are on the older version? There can be some people
who are even on version code 45 ... anything." He was right: codes 45 and 48
would have refused or lost some saved verses, and their words would not light up.
- Rule: a release never depends on how many people have updated. What an app
  version in use reads on the server is never changed or replaced.
- Codes 45 to 49 read `v1/manifest.json` and its files, for good.
- A new recording has its checksum in its name (`bn/01/1.44-<checksum>.opus`,
  chapter packs too) and is named only in a new numbered list. `audioList` in
  `lib/audio/audio_config.dart` says which list an app version reads:
  `manifest-2.json` from code 50 on. New recordings later mean a new number,
  released together with their word timings.
- After the update the phone uses the older list until the new one arrives, so
  Listen works at once and offline; then D107 replaces the saved files.
- A new phone that finds no new list on the server uses the older one, and asks
  for the new one again at the next tap or open, not a day later (review of
  code 50, 25 Dec).
- The Worker refuses to replace anything except a numbered list.
  `tools/r2/new_takes.py` uploads, reads everything back and checks that the
  older list is unchanged. It replaces `upload_audio.py`.
- Code 49 stays on the closed test and code 50 goes to Production (his call).
  The one-verse trial of 1.44 was taken back the same evening.
- Storage: about 51 MB more of the free 10 GB, no cost.
- Checks: test/audio_refresh_test.dart ("an update from an older app"),
  cloudflare/audio-worker/test.mjs.

### D113. Download all works on mobile data (25 Dec 2026)
Nabarun: "many people dont use wifi their whole life", and on the Wi-Fi rule:
"who are we to push wifi on them?"
- A tap on "Download all audio" is a clear choice, with the size beside it. On
  mobile data it now starts at once and turns "Wi-Fi + mobile data" on, with a
  short message that says so and where to change it. From then on chapters and
  improved recordings use mobile data too.
- Offline nothing changes; the message asks for the internet, not for Wi-Fi.
- Without that tap or the switch, everything is as before: the verse tapped and
  the next 3 (D77, D80).
- Updates D31 and D80. Test: test/review_pictures_test.dart.

### D114. Verse numbers in the lists stay on one line (26 Dec 2026)
Found in the bug hunt on code 50. Nabarun
approved the before/after pictures in chat on 26 Dec.
- In the chapter lists, Favourites and search, the number column had a fixed
  width. One step above normal phone text (1.15x) the Bengali 18.66 broke into
  "১৮.৬" over "৬"; from 1.5x every two-digit Bengali verse did, and some in
  English and Hindi.
- The column now grows with the phone's text size, from 52 to at most 84. Past
  that the number stops growing, so the meaning keeps its room.
- Nothing changes at normal text size.
- Check: test/verse_number_one_line_test.dart (three languages, 1x to 2x).

### D115. Download all carries on by itself after a lost connection (26 Dec 2026)
Found in the bug hunt on code 50: on a test phone a drop of 25 seconds ended it
at 325 of about 1,400 files, and it stayed there when the connection returned.
Nabarun approved the new words and pictures in chat on 26 Dec.
- It waits and carries on by itself, on Wi-Fi and on mobile data, until the
  reader taps Pause or Stop. The line above the bar says "Waiting for the
  internet: 23%".
- Started on Wi-Fi with mobile data not allowed, it waits for Wi-Fi ("Waiting
  for Wi-Fi: 23%"), so it never spends data nobody agreed to (D80). Pause and
  then Resume goes on with mobile data, as a tap does (D113).
- A try every few seconds, at most 30 seconds apart. Without a connection no
  try reaches the server, so none counts toward its free daily limit.
- A chapter pack cut off half way keeps the verses that arrived whole, and the
  rest of that chapter comes verse by verse. Before, it began again from the
  start each time and could use mobile data without keeping anything. This can
  mean more requests to the server on a very bad line, only for the packs that
  were cut.
- It still works only while the app is running.
- Check: test/download_carries_on_test.dart.

### D116. Every Settings control is its own stop for a screen reader (26 Dec 2026)
Found in the bug hunt on code 50. "Sanskrit reading", "Background volume" and
"Download all audio" were one button, so activating the heading would start the
download, and the volume bar said only "100%". Now each stands alone and says
its own name. Nothing looks different. Not listened to with TalkBack itself.
Check: test/settings_screen_reader_test.dart.

### D117. No Everyday translation and no word meanings (2 Jan 2027)
Nabarun's calls in chat, the second after seeing three samples on verse 2.47:
always below the Sanskrit, tap a word, and a closed row.
- Everyday: Plain already does this job, and everyday examples add ideas the
  verse does not say.
- Word meanings: Plain and Faithful already give the meaning. A list mostly
  helps someone studying Sanskrit, and verse 2.47 alone needs 12 rows, almost a
  full phone screen.
- Nothing in the app changes: both were already hidden, as their texts were
  never written. The unused code stays.
- The translation modes are Sanskrit, Faithful, Plain and 1922 (D51 for which
  language has which).

### D118. A small card greets readers on festivals (2 Jan 2027)
Nabarun's idea of 25 Dec; on 2 Jan he asked for it in code 52, with 23 and
26 January added, and picked the small card (A) over giving the festival the
whole screen (B, Claude's suggestion).
- **What shows.** On the day, above the verse of the day, in Simple and Full
  view: a picture, the greeting, a line of the Gita and its verse number. The
  usual verse of the day stays. A tap opens the verse; the cross closes the
  card for that day. No notification and no setting.
- **Days and verses:** Netaji Jayanti 23 Jan (3.21), Republic Day 26 Jan
  (6.32), Saraswati Puja (4.38), Maha Shivaratri (10.23), Holi and Dol (10.35),
  Ram Navami (10.31), Janmashtami (4.7), Durga Puja on Ashtami (10.41), Vijaya
  Dashami (18.78), Diwali (10.11), Gita Jayanti (18.76). The two January days
  show only on phones in India (region or clock); the festivals everywhere.
- **Dates** for 2027 to 2029 are in `lib/data/festivals.dart`. Each was worked
  out for Kolkata from the moon's position and matched with at least one
  published calendar on 2 Jan 2027: the West Bengal holiday list for 2027
  (wbxpress.com, qppstudio.net), timeanddate.com, prokerala.com,
  publicholidays.in and truecalendar.com. Not checked against a printed
  panjika.
  - Vijaya Dashami 2027 and 2028: calendars give 9 or 10 October and 27 or 28
    September. The later day is used, as in West Bengal, so nobody is wished
    Bijoya before it.
  - Saraswati Puja 2028: 31 January in the calendars found, but the lunar day
    runs into the morning of 1 February in Kolkata. Check it against the West
    Bengal list for 2028 when that is out.
  - Ram Navami 2029 is left out: 22 April in a calendar, 23 April is possible.
  - After the last date there is simply no card. Later years come with an
    update; the January days need none.
- **Pictures** (`assets/festivals/`): symbols only, no faces of gods or of
  Netaji, and no national flag. Seven are drawn by code, four are cut from our
  own picture cards.
- The ground behind the verse number reaches a little lower while a card is
  there, and the reading card always covers the pinned buttons, so Listen stays
  readable on a short phone.
- Check: test/festival_test.dart.

### D119. New features for 2027: three picked, Learn by heart skipped (2 Jan 2027)
Nabarun picked these on 2 Jan 2027 from tappable mockups on a 9:16 phone screen.
All three aim for code 52, public before 23 Jan. The first open is built (D120).
- **Living Listen: yes.** A few seconds after Listen starts, the buttons fade,
  the picture fills the screen with slow depth, and the words light up below.
  A touch brings the buttons back. He has asked to see the whole journey (next
  verse, touch, pause, the end); those details are not approved yet. It must
  run smoothly on a cheap phone or the depth is dropped (D86).
- **Simpler first open: yes.** The first screen asks only for the language, then
  today's verse opens in Simple view. "Full view" stays at the bottom right of
  Simple, one small bubble points to it on day 3, and Settings > View stays.
- **The Gita in 18 days: yes.** One chapter's key verses a day, started any
  time from a card on top of Chapters. Once started, a small "Day 4 of 18" sits
  beside "Today's verse". Not in Settings. A missed day simply waits.
- **Learn by heart: no.** Hearing a line, repeating it and hiding the words will
  not be built. The older plan for a picture-card collection and recall game was
  not discussed and stays as it was.

### D120. The first open asks only for the language (2 Jan 2027)
Nabarun's pick on 2 Jan from full-screen mockups, for code 52. It replaces the
"Simple or Full" question (D23, D80) for new readers.
- **First open:** the name, the promise and three language cards, each in its
  own words, the phone's language marked in saffron. One tap opens today's
  verse in Simple view. Why: a new reader cannot know which view suits them
  before seeing either.
- **Full view is never hidden:** its link stays at the bottom right in Simple
  view, "Simple view" stays under Listen in Full (D71), and Settings > View
  keeps both.
- **One tip** points at the "Full view" link, once, from the third day after
  the first open: "Want to go deeper?" It follows the rules of the other tips
  (D41), sits above Listen without covering it, and never shows to someone who
  has already opened Full view. At big text it waits until the link, at the
  end of the page, is on screen. Hindi and Bengali leave out "other
  translations", as they have only Plain (D51).
- **Readers from before** notice nothing: their view stays and the tip is only
  for those who started this way (saved value `full_view_tip`), or who turn on
  "Show tips" in Simple view.
- Check: test/first_open_test.dart.

### D122. Home screen widget with today's verse (2 Jan 2027)
Nabarun: "lets build this". He chose B from full-screen drawings: the picture
beside the words.
- Shows the verse of the day, the same one as the app (D75): its picture, its
  number and the Plain meaning, in the app's language, light or dark as chosen
  in the app. Works offline. A tap opens that verse, like a tap on the daily
  reminder (D77).
- 4 x 2 when added, and it can be resized. From 250 dp high the picture moves
  to the top and the words get bigger. The words take the largest size that
  fits; the smallest is 13 dp. Linked verses (2.62, 5.8, 12.13, 12.18, 16.1)
  are shown together and may end in "…" at the smaller sizes.
- Where "Daily verse · 2.47" has no room, only the verse number stays.
- It uses the phone's own fonts: Android does not let a widget use ours.
- Settings has a row under the daily reminder, "Show it on your home screen",
  with an Add button that opens the phone's own box. Once the widget is there
  it says "Added". Phones that cannot add a widget this way show no row.
- It never slows the app (D86): the widget is drawn by Android's own code
  without starting the app, off the main thread, from one small file
  (`assets/data/widget_daily.json`) made from the app's data. A test fails if
  that file and the app differ.
- The verse changes just after midnight by an inexact alarm that never wakes a
  sleeping phone, and again after a restart, an update or a new time zone.
- Checks: test/home_widget_test.dart, test/home_widget_data_test.dart, and on
  test phones the emulator suite "widget" (tools/widget_test.sh). Any change to
  the widget runs that suite.

### D123. Living Listen: the picture fills the screen (2 Jan 2027)
Nabarun picked it from D119, saw its whole journey on a film and said "This is
perfect... Please go ahead and add it". For code 52, in both views.
- **Opens** 3 seconds after Listen starts sounding: the verse's picture fills
  the top two thirds with slow depth, the words light up below it.
- **Next verse:** slides in over the old one on the whole screen; a small label
  such as "Verse 2.48" shows for 3 seconds. The page underneath turns too.
- **A touch** (or Back) brings the normal screen and its buttons back while the
  voice goes on; 5 seconds after the last touch the picture returns. **To
  stop:** touch, then Pause. The normal screen stays. After Resume the picture
  returns in 3 seconds. At the end of the chapter or timer the normal screen
  comes back by itself.
- **Settings switch** "Whole-screen picture", right under "Listen
  continuously", on by default (his request the same day). Off: Listen works as
  before. Saved value `living_listen`.
- **The screen stays on** while the picture shows, for up to 10 minutes without
  a touch, and not when the reader chose a sleep timer longer than the daily 5
  minutes: whoever chose one is going to sleep.
- **Stays away** with a screen reader, while a tip or a sheet is open, and when
  the phone is in another app. "Remove animations": the picture stands still
  and changes without sliding.
- **Speed first (D86):** a few bundled numbers per picture bend it, no shader.
  On two test phones a frame took about 40 to 50% less drawing work than a
  verse swipe (run 53250578229; these phones draw on the processor, so it is a
  comparison, not proof for a real cheap phone). If a phone still cannot keep
  up, the picture stands still by itself.
- **Depth files** `assets/living/` (0.8 MB) are made once by `tools/living/`;
  23 clear subjects are cut out, the rest bend softly. All 198 were looked at.
  A new or changed picture must go through the tool.
- During the Sanskrit, which has no word times, the half-verse being recited is
  lit, judged by how far the recording is. It can be a moment early or late.
- Found on the test phone with it: in light mode the phone's own clock was white
  on a light page, in the public app too. Every screen now says which colour its
  icons need (`barStyle` in `lib/theme.dart`).
- Check: test/living_listen_test.dart; on a test phone, the suite "living".
