# Shashwat: free Bhagavad Gita app for Android

Store title: "Shashwat: Bhagavad Gita Daily". Repo: NabarunCode/shashwat.

Read `docs/HANDOFF.md` first: it holds the full research, every decision and its
reasons, from the planning chat on 7 Dec 2026. `docs/plan.html` is the visual plan.
`design/` holds the home screen mockups (Full mode and Simple mode).
`docs/GUIDE.md` is the complete manual: 22 lessons for readers, then the owner's part.
`docs/DECISIONS.md` is the log of every locked decision. When a decision is
locked, add a dated entry there and update this file to match.
`docs/STATUS.md` shows progress: update it whenever work lands or starts.
`docs/DESIGN.md` is the UI spec (screens, navigation, menus, layouts, sizes,
states; D34): update it in the same PR as any UI change.
`docs/HANDOFF-CHATGPT.md` briefs ChatGPT, which also works on this repo: code goes
through branches and PRs (`claude/...`, `chatgpt/...`), never straight to main.

## The promise (never break)
- Free forever: no paywall, trial, subscription, ads or locked feature.
- No account needed. Works offline. No tracking.
- Optional tips only after launch, via Google Play Billing: one-time consumable
  ₹100 / ₹500 / ₹1,000, unlock nothing, called "tips". "Buy me a coffee" link only
  on the website and GitHub, never in the app (D66).

## Product rules
- All ages. Simple mode (big text, one language, Listen, Previous, Next) and Full
  mode (features revealed gradually); new readers start in Simple (D120).
- Read-only: users read and listen; no recording or typing.
- Today = one verse (~1 min audio) + "Continue the reading" for the passage.
- Translation mode per verse: Sanskrit / Faithful / Plain / 1922 (no Everyday
  and no word meanings, D117).
- Picture card per verse: Gita's own images first, each card distinct, Krishna
  shown symbolically, made with Qwen-Image or
  FLUX.1 [schnell] (Apache 2.0; never FLUX.1 [dev]), checked by hand (D26).
- Gamification: weekly rhythm (5 of 7 days), chapter wheel, card collection,
  recall game. No resetting streaks, leaderboards, paid repairs or guilt.
- One reminder a day, inexact alarm, backs off after 3 ignored days, stops at 7.

## Content rules
- Sanskrit text, own scholar-reviewed translation, and public-domain texts only.
  Keep a source and licence note for every text (India: author's life + 60 years).
- Never use, or seek permission for, modern copyrighted translations or
  commentary. English (D8): our own Faithful and Plain, written by Claude from
  the Sanskrit; Annie Besant (1922 Madras edition, public domain) kept as a
  credited "1922 translation" and fallback.

## Tech
- Flutter (decided 7 Dec 2026). Text in one bundled JSON file (`data/gita.json`;
  SQLite was not needed). Pictures bundled in the app. Audio on Cloudflare R2,
  downloaded per chapter (D42). Progress on device. No AI chat in the MVP.
- Google Play only; no F-Droid build (D66).

## Decisions (details in docs/DECISIONS.md)
Locked 7 Dec 2026: name Shashwat; Flutter; launch in English, Hindi, Bengali;
no Manusmriti in v1; own and public-domain translations only; Play developer
account created ("Shashwat App", personal); this repo is the source
of truth (public since 11 Dec, D67); app id `in.shashwat.gita` (D11); app created in Play Console
8 Dec 2026 (D12); Play builds are .aab bundles from GitHub Actions, signed
with our upload key held in repo secrets (D13); Play setup and declarations
done (D14); closed test live 8 Dec 2026 (D15); public on Google Play since 24 Dec 2026 (code 45); phone-test fixes
(D17); meaning-first verse layout, Sanskrit collapsed but never hidden (D18).
In-app update banner via Play (D19). Google Play only, no F-Droid (D66).
Play bundles are built by hand on main when an upload is wanted; PR checks run only for app changes, emulator tests by hand (D37, saves Actions minutes; replaces D20's build on every merge).
Second phone test (D21): reopen at the last verse, swipe, one text size 1× to
1.75× shown on the A+ button, verse lists meaning-first, favourites (star).
Hindi and Bengali Plain meanings written by Claude, scholar-reviewed (D22).
UX review panel (D23): Next is the main button; Feelings list + Tele-MANAS;
read after 8 s or Next; About the texts; 1922 chip; teal = tappable. Later
replaced in part: bar Verse of the day · Read · Feelings (D48), Listen real
(D42), no "Read the verse" button (D55), daily list instead of 2.11 (D48).
Header buttons round in both views, no captions, overruling D23; verse swipe
follows the finger and settles softly, off with "Remove animations" (D25).
UI guard (D27): design lock test + golden screenshots on every app PR, with
before/after pictures; Nabarun approves visual changes in chat, no label.
Release notes (D32): each app PR adds reader-facing lines under "Unreleased"
in `docs/CHANGELOG.md`; the build files them per code. Every .aab hand-off
includes the notes to paste (cumulative since the last uploaded code).
Versions (D28): every Play build gets a new version name automatically
(MAJOR.MINOR in pubspec, patch from tags); PR titles become "What's new",
so write them in plain words.
ChatGPT review fixes (D29): reading groups are one page in Full view too,
"Read the full passage" shows every verse on the Wisdom path, smaller
picture at big text on short screens, dimmer picture in dark mode, 18.66
and 16.5 "do not grieve" in Hindi and Bengali.
English style: own Faithful + Plain, Besant 1922 as classic (D8).
Reading paths: full text and a Wisdom path of 655 verses (D9); Wisdom path default for new installs (D45).
Reading groups: linked verses shown as one card, numbers kept (D10).
Emulator tests on GitHub Actions (D16), now by hand only (D37, D53).
Phone-test fixes (D17, 8 Dec 2026): steady verse heading, pada line breaks,
passages for every verse, diya launcher icon.
Later (D19 to D24): update banner; auto upload (D20, replaced by D37);
second phone-test fixes; Hindi and Bengali drafts; UX panel changes; Play
Integrity left off.
Picture cards (D26): muted halftone style, prompt pack in `design/picture-cards/`,
rendered with Qwen-Image on Hugging Face; 108 cards plus 90 chapter murals,
pictures 2:1 in their slot, full-bleed behind it (D63).
Swipe hint (D30): first verse peeks a third toward the next and back, one
line "Swipe to see the next verse", gone after the first swipe, button or tap.
Audio (D31, D33, 10 Dec): meanings by Indic Parler (EN, HI);
Bengali in Nabarun's own voice
cloned with IndicF5, Kolkata accent only (D35, D40).
Spoken Sanskrit by Aryan (Indic Parler) is the default; Vagdhenu chant is an
option in Settings (D39). Every audio file -16 LUFS, peak -1.5 dBTP, checked
by `tools/audio/loudness.py` before any hand-off; never let Nabarun find a
measurable fault (D38). Grouped pages play chant then meaning per verse;
files keep `audio/v1/{lang}/{ch}/{verse}.opus` with a checksum index (D31).
First-use tips (pulse + one-line bubble, one at a time, "Show tips again")
and pinch to resize text (D41, PR #33). Audio on Cloudflare R2 Standard
class only, never bundled; first Listen fetches one verse, then the chapter
in the background, kept offline; Settings "Download all audio" / "Delete
downloaded audio"; low-volume note. All 700 verses rendered on Hugging Face
(about $8); R2 free tier checked 10 Dec (D36). Listen first shipped in code 21.
UI design document (D34): docs/DESIGN.md plus a clickable screen map.
First-use hints and pinch (D41, 10 Dec): pulse + one-line bubble on the
language and A+ buttons, one per open, never in the first 10 s or during
Listen, "Show tips again" in Settings; no fake taps. Pinch steps the text
size 1× to 1.75×, no wrap.
Listen backend (D42): private R2 bucket `shashwat-audio` behind a free
workers.dev Worker (100,000 requests a day cap, never billed), app-signed
URLs; layout `v1/{sa-spoken,sa-chant,en,hi,bn}/CC/C.V.opus`, `v1/bed/`,
`v1/manifest.json`. Nothing may ever be charged to Nabarun's card.
Background sound (D43): tanpura drone from our own code, looped about 20 dB
under the voice, Settings switch and volume, served from `v1/bed/`.
Two views only (D44): in Simple view a verse picked from any list opens in
Simple view; the Full verse page has the same round Language and A+
buttons as the home screens, no "Tt" icon.
Simpler Chapters (D45): two-line chapter rows, path switch in both views,
Wisdom path is the default for new installs; bn "মূল শিক্ষা", hi "मूल सीख".
One verse screen (D46): Full view's verse page uses Simple's frame (header
Language, A+, Settings; verse heading; big Previous/Next + Listen); from a
chapter, Next runs on into the next chapter.
Listen (D47): a line fills along the Listen button's bottom while audio
downloads; Listen plays on after leaving the app, with Pause and Stop in the
notification and lock screen (Play foreground-service declaration needed).
Verse of the day (D48): Full view's Today tab is "Verse of the day", one
self-contained item a day from a hand-picked list (`lib/data/daily_verses.dart`),
Previous/Next and swipe through that list; no "Hard day?" card (Feelings tab
instead); Settings has a "Show tips" switch and the version number.
Docs freshness (D49): a PR changing `lib/` must update docs/STATUS.md, and
new D-numbers in code need their DECISIONS.md entry (PR check); each Play
bundle build writes its code into STATUS.md's "Latest build" line.
Translation chips follow the language (D51): Hindi and Bengali show Sanskrit
and Plain only (no own Faithful yet; 1922 is English); English keeps all four.
Full view's bar on every Full reading screen, verse screen included (D52);
every entry point is in test/screen_map_test.dart.
Emulator robot (D53): before a release, a robot on two emulators taps every
button in Simple and Full view (en, hi, bn) and reports crashes, dead ends and
Full reading screens without the bar; report-only, no failure emails. Manual,
not a release gate (12 Dec): run it before releases with many visual changes.
Swipes chain like a photo gallery (D54): a flick or Next tap during a slide
moves on one past it, on every verse screen (test/swipe_chain_test.dart).
Verse screens alike (D55): no "Read the verse" or "Today" buttons; Full's
Verse of the day pins Previous/Next then Listen like Simple; a test fails if
a button opens what is already on screen. Same day, 12 sweep fixes: meaning
before the translation switch, Simple's heading on the Full card, "Daily
verse" bar label, one muted view link under Listen, 48 dp stars.
One frame (D56): Simple home, Full's Daily verse and the verse screen share
one header and every size from `lib/widgets/verse_frame.dart` (28 px title,
20 dp margins, no card around the verse, 22 px meaning); the parity test
measures them against Simple. Views differ only in features shown, never
in text size or legibility; the A+ step survives a view switch.
Reviews catch what Nabarun catches (D57): test/view_diff_test.dart diffs
every visible element of Simple vs Full (allow-list = features only);
test/control_purpose_test.dart fails on buttons that repeat what is shown
or do what another does, pills that do nothing, tags on the picture;
tools/review/replay_finds.sh proves both on the commits before his past
finds (add each new find of his to tools/review/past_finds.tsv). Release
review adds a fresh-eyes reviewer with no build context
(docs/review-fresh-eyes.md). Allow-list lines need his OK.
Daily reminder (D59): Settings switch + time, notification carries the verse
of the day; each open plans days 1, 2, 3, 5, 7 (inexact), then stops.
Share (D60): share icon beside the star on every verse heading sends a
1080 px picture (now 9:16 full bleed, D69) (picture, Plain meaning, Sanskrit, diya + "Shashwat").
Wheel motion (D61): a newly finished chapter's spoke draws itself once when
the wheel is on screen (saffron over teal, one ring glow); off with Remove animations.
Settings order (D62): Language, reminder, theme, Listen group, view, path,
Sanskrit switches, tips, then promise, About, version (test/settings_all_rows_test.dart).
Full-bleed pictures (D63): the verse picture runs edge to edge from the
screen top to its slot, soft copy behind a see-through reading card, never
enlarged past 1.5x, parallax and fade on scroll; no decorations.
Translation switch stays under the meaning (D64, his confirmation 12 Dec).
One Chapters title (D65): Simple and Full both show the 24 px saffron
"Chapters" heading; Simple's page keeps only Back in its bar.
Repo public since 11 Dec (D67).
Side margins stay 20 dp (his call 18 Dec, D72); the bleed's faded band is
baked once per verse, never redrawn per frame (test/perf_test.dart).
View link (D71): "Simple view" under Listen on every Full verse screen,
opening Simple on that verse; on phones under 720 dp or at big text it
ends the page.
Reader changes (D68, 18 Dec): at big text the view link moves to the page
end and, under 720 dp, the picture slot folds away; Listen tap pauses
(Stop in the notification); Continue card on top of Full's Read tab;
path "Full reading" renamed "Every verse".
One row (D73, 18 Dec): Previous and Next are 56 dp arrows either side of
Listen in one pinned row, see-through arrows on the picture's sides, the
view link still under Listen; Full's bottom bar slides away while reading
down and returns on scroll up; header "Shashwat", label names the chapter;
no own credit line, no "Read together" line.
Shared picture (D69, 18 Dec): full bleed at 9:16, 1080 x 1920, picture
across the top; long groups step down in size, a few grow slightly taller.
Bengali digits from Noto Sans Bengali inside the bundled Hind Siliguri
(tall ১), and "Download all audio" resumes its percentage (D70, 18 Dec).
Replaced entries in docs/DECISIONS.md carry a "Now:" line naming what
replaced them.
Log every decision in docs/DECISIONS.md the same day it is made, unasked.
Chapter packs (D74, 19 Dec): audio also as one pack per chapter of each
set on R2 (`v1/packs/<set>/CC.pack`, in the manifest under `packs`), so
"Download all" is 36 Worker requests, not 1,402; manifest once a day.
Same verse of the day for everyone, counted from 20 Dec 2026 (D75).
Simple view opens on today's verse each new day, with "Continue at 4.5"
beside "Today's verse" (D76).
Review bug fixes (D77): reminder tap opens its verse, Simple counts a read
after 8 s, chapter audio on Wi-Fi only (next 3 verses on mobile data).
View switch keeps the verse (D78): Daily verse to Simple shows that item;
Simple to Full opens the verse's Full page with the bar (Read marked);
Settings' switch does the same.
No dimming while verses slide; the slide and slight drift stay (D79).
Verses laid on top like pages (D81, 19 Dec): the new verse slides over
the old one with a soft edge shadow, the old one moves a quarter; no page
fold (stutter risk); each picture drawn once (test/perf_test.dart).
Words light up (D82, 19 Dec): while Listen reads the Plain meaning, a soft
saffron tint slides from word to word, words ahead a little softer;
timings bundled in assets/data/word_times.json, made once with Whisper
(tools/audio/word_times/); a re-rendered audio file needs re-timing.
Review pictures (D80): Download all shows size, space, Pause and Stop;
Settings > Advanced holds mobile data (Wi-Fi only default), the D76
switch, Sanskrit switches, tips and delete; a one-time note when mobile
data limits Listen to 3 verses; Tele-MANAS tap-to-call in India,
findahelpline.com elsewhere; "69 of 72 verses"; "Reading works offline";
48 dp view switch; stronger control outlines (Palette.outline).
Speaker line (D83): Simple shows "Krishna said:" above the meaning like
Full, colon in both; midnight refresh, reminder zone after travel, update
banner keeps Later.
Verse search (D85): one box under "Chapters" in both views; verse number
or a word at a word's start, reader's language first, then English and
Sanskrit; tap opens the verse in the current view. Topics stay in Feelings.
Performance over features (D86, standing rule): a feature must never make
the app slower; if it can't be made fast, drop it. Work while the reader
waits gets a timing test (search: test/search_perf_test.dart).
Back goes home (D87): Back on Full's Read or Feelings tab goes to Verse of
the day; only the home screen leaves the app (test/back_navigation_test.dart).
The robot presses the phone Back on every screen and fails on taps that
change nothing; the emulator run includes Android 16 and real adb Back.
Gentle picks (D88): Feelings, the daily verse and the reminder never show a
verse that shames, threatens, dismisses grief or urges a fight when read
alone; the full text keeps every verse (test/gentle_picks_test.dart).
Privacy policy in the app (D89): last Settings row, bundled text in en, hi,
bn; `store/privacy-policy.md` is the hosted page's text; corrections email
in About the texts.
Phone player proven on a release build (D90): `res/raw/keep.xml` keeps
audio_service's icons; every release walkthrough checks the shade and lock
screen. The player shows "Shashwat · Bhagavad Gita", the diya and the
verse's picture (D91).
Continuous listening (D93, built for code 43): Settings switch "Listen
continuously" (on by default since D98; switched on once for everyone on the first open after code 44, then the reader's choice is kept, D99) + one-time tip; "Listen to this chapter" on chapter
pages (whole chapter, mobile data too); plays on with the page and picture,
tanpura without gaps, fades out; stops at chapter end unless a timer
(15/30/60 min, moon on the Listen button) runs; Daily verse one verse;
phone player keeps the verse bar, line "18 min left · Shashwat" (his pick A).
Phone's player (D92): a moving bar that can be dragged, one per verse;
Previous, Play/Pause, Next, no Stop; title "Verse 4.25 · Knowledge and
Action", "Shashwat · Bhagavad Gita" fixed below. Any player change runs the
emulator suite "player" (tools/player_test.sh).
A call keeps the player protected (D97): when a call or another app only
borrows the sound, Listen keeps its foreground service for up to 10 minutes,
or Android 17 could bring it back silent; any other pause gives it up.
`KeepPlayer.kt` does it; audio_service is pinned for it.
Download all bar (D96): done solid teal, rest pale, like the Listen button's line.
Manual: `docs/GUIDE.md` + `docs/guide/` (lessons for readers in plain words,
owner's pages apart). RULE (D94, Nabarun 23 Dec): every decision change and
every new feature goes into the manual too. The PR that changes the app
updates the matching lesson in the same PR (the docs check fails a `lib/`
change without it); a decision made without code goes into its lesson or
`docs/guide/owner-4-not-built-and-unchecked.md` the same day. Retake the
pictures (`tools/guide/`) when a screen changes. "Manual check" runs
`tools/guide/check.py` on PRs: a file, text, saved value or decision with
no lesson, or a broken link or picture, fails.
"Listen continuously" on by default (D98, next release after code 43):
the tip says it can be turned off; on mobile data a tap fetches only the
next 3 verses (no chapter packs).
One-time switch-on (D99, 24 Dec): the first open of the version after
code 44 sets "Listen continuously" back to on for everyone (saved value
`listen_on_reset`); Simple view stays on its day while Listen plays past
midnight.
The page follows the word being read (D100): on a long verse the page moves up
softly, about a line at a time (never a big jump: "It jerks a lot", 25 Dec); a
scroll by hand always wins. Motion locked by him 25 Dec.
`lib/widgets/follow_spoken.dart`, test/follow_spoken_test.dart.
Daily verse plays on (D101, 24 Dec): with the switch on, Listen on the
Daily verse and Simple's today plays on for 5 minutes into what Next
shows; moon offers 5/10/15/30/60 min, no chapter end; one tanpura
throughout. Switch off: one verse.
Listen never leaves the reader behind (D102, 24 Dec): a lost connection
makes it wait on its verse up to 1 minute, never skip; paused stays paused on
a swipe; its Settings switch works while it plays; a passage opened over it
stops it. Listen tests ask what is heard, shown and marked read
(test/listen_keeps_place_test.dart).
Every verse lights up in all three languages (D103): the 13 Bengali ones
Whisper could not time come from `tools/audio/word_times/second_pass.py`; a
test fails if any verse has no times. Anything left out of a batch is logged
in docs/STATUS.md as open work.
Header stays readable while the page scrolls (D105, 25 Dec): the soft
ground behind it never gets shorter than the header; nothing changes at rest.
Once the heading is gone that band is see-through, stronger only behind the
name and date (D106; test/header_over_picture_test.dart keeps 4.5:1).
Listen can leave the Sanskrit out (D104, 25 Dec): third choice "Off, meaning
only" under Settings > Sanskrit reading (Spoken stays the default); then no
Sanskrit is played or downloaded, 1 s between pages when playing on; the text
stays on the page (test/listen_meaning_only_test.dart).
Re-recorded audio (D107, 25 Dec): saved files whose checksum changed are
replaced when the app opens on Wi-Fi, only those; offline the old take plays;
a list from before an upload is asked for again. Word timings hold both
takes (`bn`, `bn+`).
Bengali recorded again (D108, 25 Dec): all 701 meanings, commas pause and full
stops never rise; `tools/audio/bengali/full.py` makes and checks them,
spoken spellings in `spell.py`, his vowel rules by meaning in `vowels.json`
(দেখে dyakhe = sees, dekhe = having seen; করে the same way), vowels short
(`length.py`). Played by code 50 and later only.
Shared verse links to the app (D110, 25 Dec): the message adds "Read it in the
Shashwat app:" and the plain Play link (no tracking tag); the diya and name sit
on the verse number's row of the picture, inside a 4:5 trim.
After the timer (D111, 25 Dec, his find on code 48): Listen tapped on the
verse where the sleep timer stopped it after a finished verse plays the next
verse with the same timer again; moved away, stopped mid-verse, nothing
after, or switch off: the verse on screen. In-app button only.
Every app version keeps its own recordings (D112, 25 Dec, his rule): a release
never depends on how many people have updated. Files and lists an app in use
reads are never replaced (the Worker refuses); new recordings get their
checksum in their name and a new numbered list (`audioList`, `manifest-2.json`
from code 50) with their word timings: `tools/r2/new_takes.py`.
Download all on mobile data (D113, 25 Dec): a tap starts it and turns "Wi-Fi +
mobile data" on, with a message; never push Wi-Fi on readers.
Lists and downloads after the code 50 bug hunt (26 Dec; D114 and
D115 approved by him 26 Dec): verse numbers in lists stay on one line, the column grows
with the phone's text size, 52 to 84 dp (D114); Download all waits for a lost
connection and carries on by itself, Pause and Stop still rule, a cut-off
chapter pack keeps its whole verses (D115); each Settings control is its own
stop for a screen reader (D116).
Tablet layout (D109, 25 Dec, for the release after code 49): `ScreenShape`
picks by window size. Sideways from 840 dp wide: picture left, verse right,
side bar, Chapters and Feelings in two panes. Upright over 600 dp: full-width
picture. Phones unchanged. Pictures centred on their subject by
`lib/data/picture_crops.dart` (a new or changed picture needs a look there);
test/tablet_test.dart.
Features for 2027 (D119, 2 Jan, for code 52, partly built): Living Listen (D123), a first open that asks only for the
language, and the Gita in 18 days; Learn by heart is skipped.
Festival card (D118, 2 Jan 2027, his pick A, for code 52): on 11 days a year a
small card with a picture, greeting and verse sits above the verse of the day in
both views until closed. Dates and verses in `lib/data/festivals.dart` (2027 to
2029; add years there, checked against published calendars); 23 and 26 January
only in India. Symbols only. test/festival_test.dart.
First open (D120, 2 Jan 2027, his pick, for code 52): only the language is
asked, then today's verse in Simple view; one "Want to go deeper?" tip on the
"Full view" link from day 3, never for readers from before or who already opened
Full (`full_view_tip`). test/first_open_test.dart.
Home screen widget (D122, 2 Jan 2027, for code 52): today's verse, picture
beside the words, picture on top when stretched tall; drawn by Android without
the app (`DailyVerseWidget.kt`, `VerseCard.kt`) from
`assets/data/widget_daily.json`: after a change to the daily list, a
translation or a picture run `WIDGET_DATA=1 flutter test
test/home_widget_data_test.dart`. Settings row "Show it on your home screen".
Any widget change runs the emulator suite "widget" (tools/widget_test.sh).
Living Listen (D123, 2 Jan 2027, his OK on the film, for code 52): 3 s after
Listen starts the picture fills the screen with slow depth and the words light
up below; a touch brings the buttons back, the picture returns 5 s after the
last touch; Settings > "Whole-screen picture", on by default. Depth per picture
in `assets/living/`, made by `tools/living/`: run it for every new or changed
picture and look at the result. test/living_listen_test.dart.
Pending: on-device build route.

## Quality standard (D50, never skip)
Every UI or audio change is held to Nabarun's own standards, from his skills
nabarun-web-craft and nabarun-game-juice (and nabarun-review-board for big
reviews). In short:
- **Right on the first pass.** He should never be the one to find a flaw.
  Run every check below yourself before showing him anything.
- **Judge by pixels and real use, not code.** Look at screenshots and the
  real interaction (swipe, tap, scroll, speed, sound), not the widget tree or
  `textContent`. Screenshot the exact frame that matters, including the
  first frame after a transition.
- **Motion with meaning.** Movement mirrors what happens (a verse slides in
  from the side it comes from; it does not fade in place). Short and smooth,
  never jumpy, and always a "Remove animations" (reduced-motion) fallback.
  Volunteer one or two tasteful motion ideas with any UI work.
- **Siblings behave the same.** Simple and Full view, every language, every
  similar control: same behaviour, same animation, same sizes.
- **Test the failure and edge paths**, not just the happy path: offline, no
  audio yet, first launch, last verse of a chapter, longest Bengali label,
  biggest text size, small phone with big system text, tablet.
- **Use the full screen, uncluttered.** No dead voids or cramped corners;
  feedback lives on the element that acted, not as permanent decoration.
- **Contrast in light and dark.** Check every element on the surface it
  actually sits on, in both themes. Green and red mean only right and wrong.
- **Copy:** plain, humble, no em dashes; Bengali in Kolkata style.
- **Give real opinions.** His suggestions are hypotheses: push back with
  reasons when something better exists.
- **Measure what can be measured** (loudness, sizes, contrast, overflow)
  with a check in the pipeline, never by eye alone (D27, D38).

## UI changes (D27, never skip)
- Before any UI change, read the decisions it touches in docs/DECISIONS.md
  and the approved sizes in `test/design_lock_test.dart`. Never shrink, move,
  recolour or remove an approved element as a side effect of another change.
- Run `flutter test test/design_lock_test.dart` and
  `flutter test --tags golden` before pushing. If a golden changes, look at
  every changed picture yourself first; only intended changes may be
  approved with `--update-goldens`, and the PR must say which screens
  changed and why.
- A locked value changes only with Nabarun's OK: add a DECISIONS.md entry
  and change the number in the design lock test in the same PR.
- A visual change needs Nabarun's OK in chat before merging: show him the
  before/after pictures (2 or 3 clear pairs, not a contact sheet) and say
  which screens changed and why. His chat OK is the approval; there is no
  label or GitHub click. Never merge with the UI guard red.

## How to work with Nabarun
- HARD RULE (11 Dec 2026): never state anything that has not been verified.
  If it was not checked, say "not verified" instead of guessing.
- Verify facts (Play policy, prices, licences, dates) with a web search before
  stating them; say what could not be verified.
- Answer every question in his message explicitly.
- Flag anything that burns many tokens or adds running costs.
- Push back with reasons; give one recommendation, not a menu.
- No em dashes in app copy. Bengali copy in Kolkata-style Bengali.
- Confirm before any large build or code generation.
