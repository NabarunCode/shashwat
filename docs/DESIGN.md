# Shashwat UI design

How the app looks and moves: every screen, how screens connect, the menus,
what sits where, what each control does, and the states a screen can be in.
Written from the code on `main` (10 Dec 2026; whole file checked against
the code and DECISIONS.md on 17 Dec 2026), `docs/DECISIONS.md` and the
locked values in `test/design_lock_test.dart` (D27).

Visual version (clickable flow map with screenshots):
https://claude.ai/artifact/TZ9n9tUExirqfCYSTGBWRk
Copies in the repo (open in a browser): [design/screen-map.html](design/screen-map.html)
(screenshots in `docs/design/img/`) and the Listen audio plan
[design/audio-plan.html](design/audio-plan.html).

How the flows behind the screens work (app architecture, content and data,
Listen audio, picture cards, release pipeline, UI guard):
[architecture/README.md](architecture/README.md).

**Keep this file current.** Any PR that changes a screen, a control, a
route or a locked size updates the matching section here in the same PR.

Legend: **Built** = in the app on `main`. **Planned** = decided, not built
yet (marked *Planned* everywhere below). Sizes are in dp at 1x app text and
phone font 1.0; locked sizes are minimums (D27).

---

## 1. Screen inventory

| # | Screen | Where in code | Reached from | Status |
|---|---|---|---|---|
| S1 | Welcome (first launch) | `screens/welcome_screen.dart` | App start when no mode is saved | Built |
| S2 | Simple home | `screens/simple_home.dart` | Welcome (any language, D120), Settings, "Simple view" buttons | Built |
| S3 | Full home, Verse of the day tab (D48) | `screens/full_home.dart` (`TodayTab`) | Settings, "Full view" | Built |
| S4 | Full home, Read tab | `screens/read_screen.dart` (`ReadTab`) | Bottom bar "Read", chapter wheel card | Built |
| S5 | Full home, Feelings tab | `screens/feelings_screen.dart` | Bottom bar "Feelings" | Built |
| S6 | Chapters (Simple) | `ReadTab` inside its own page | Simple "Chapters" button | Built |
| S7 | Chapter verse list | `ChapterScreen` | Tap a chapter in S4 or S6 | Built |
| S8 | Favourites | `FavouritesScreen` | "Favourites" row at top of S4 / S6 | Built |
| S9 | Verse screen (pager), Full view only (D44) | `screens/verse_screen.dart` | Continue card, any verse row, passage link, a feeling (in Simple view these open S2 instead) | Built |
| S10 | Settings | `screens/settings_screen.dart` | Gear button on S2 or S3 | Built |
| S11 | About the texts | `screens/about_texts_screen.dart` | Settings, under the promise line | Built |
| S12 | Privacy policy (D89) | `screens/privacy_screen.dart` | Settings, last row | Built |
| O1 | Language sheet | `widgets/language_picker.dart` (`showLanguageSheet`) | Language button (অ A अ) on S2, S3 | Built |
| O2 | Update banner | `update/update_banner.dart` | Shown above every screen when Play has a new version | Built (Play builds only) |
| O3 | Swipe hint | `widgets/swipe_hint.dart` | First verse shown in S2 or S9 | Built (D30) |
| O6 | Home screen widget | `android/.../VerseCard.kt`, `DailyVerseWidget.kt` | Settings > Show it on your home screen, or the phone's widget list | Built (D122) |
| O5 | First-use hints | `widgets/first_use_hints.dart` | Language or A+ button on S2, S3, S9, one per open (D41) | Built (D41) |
| O4 | Listen notes (low volume, offline, could not load) | `ListenButton` | Listen | Built (D42) |
| P1 | Listen player states (Listen, Getting audio, Pause, Resume) | `ListenButton` | Listen buttons | Built (D42) |
| P2 | Audio settings rows | `AudioSettings` | Settings | Built (D42) |

`ComingSoon` (`screens/coming_soon.dart`) is a spare placeholder, not used by
any route now.

---

## 2. Navigation map

```mermaid
flowchart LR
  start([App start]) -->|no mode saved| W[S1 Welcome]
  start -->|mode = Simple| SH[S2 Simple home]
  start -->|mode = Full| T[S3 Verse of the day]
  W -->|tap a language| SH

  subgraph Full home bottom bar
    T <-->|tab| R[S4 Read]
    T <-->|tab| F[S5 Feelings]
    R <-->|tab| F
  end
  T -->|chapter wheel card| R
  T -->|Continue card / passage link| V[S9 Verse]
  R -->|chapter row| C[S7 Chapter]
  R -->|Favourites row| FV[S8 Favourites]
  C -->|verse row, Full view| V
  FV -->|verse row, Full view| V
  C -->|verse row, Simple view| SH
  FV -->|verse row, Simple view| SH
  F -->|feeling row| V

  SH -->|Chapters| SC[S6 Chapters]
  SC -->|chapter row| C
  SC -->|Favourites row| FV
  SH -->|passage link: first verse| SH
  SH -->|swipe / Previous / Next: the passage or list in order, else the path| SH

  V -->|swipe / Previous / Next| V
  T -->|swipe / Previous / Next: the daily list| T
  SH -->|Full view: today's verse| T
  SH -->|Full view: any other verse, Read marked| V
  T -->|Simple view link: same daily item| SH

  T -->|gear| S[S10 Settings]
  SH -->|gear| S
  S -->|About the texts| A[S11 About]
  S -->|Privacy policy| PP[S12 Privacy]
  S -->|Reading mode changed: same verse, D78| SH
  S -->|Reading mode changed: same verse, D78| T
  T -.->|language button| L[(O1 Language sheet)]
  SH -.->|language button| L
```

Rules:
- **Back** (Android back or the app bar arrow) pops one page. Only the
  home screen leaves the app: Simple home, or Full's Verse of the day tab.
  On Full's Read or Feelings tab, Back goes to Verse of the day (D87).
- **Read the full passage** in Simple view slides back to the passage's
  first verse like Previous (D87); with Remove animations it jumps.
- **Changing mode** (Welcome, Settings, "Simple view", "Full view")
  replaces the home screen and clears every page above it.
- **Two views only (D44).** In Simple view, tapping a verse in Chapters
  (S6), a chapter (S7) or Favourites (S8) closes those lists and shows the
  verse on Simple home (S2). S9 opens only in Full view.
- **Tabs** keep their scroll position (they live in one stack).
- **Swipe** moves between verses on S2 and S9, and between daily items on
  S3 (D48). On S9 opened from a chapter, Next runs on into the next
  chapter (D46); opened from a passage, Favourites or a feeling's three
  verses, it stays inside that list; from the Continue card it walks the
  reading path.
- **Reopen**: during a day the app opens on the last verse read (D21).
  Simple shows it directly; on the first open of a new day it shows
  today's verse with a teal "Continue at 4.5" link right of "Today's
  verse" (D76), gone once the reader moves or taps it. Full shows the
  last verse as the "Continue where you left off" card at the top of the
  Read tab (D68).
- **View switch** (D78): the verse on screen comes along. Daily verse to
  Simple shows that daily item; Simple to Full opens the verse as S9 over
  the Read tab (bar shown, Read marked), or Daily verse for today's
  verse; Settings' Simple / Full choice does the same.

---

## 3. Menu and settings tree

```
Header buttons (S2 and S3, same three, 56 dp circles, D25)
├── Language  (অ A अ fan)  → O1 sheet: English / हिन्दी / বাংলা
├── Text size (A+ with "1×")  → cycles 1× → 1.25× → 1.5× → 1.75× → 1×
│     also: pinch the verse area with two fingers, one step per pinch,
│     stops at 1× and 1.75× (D41)
└── Settings (gear)  → S10

Full home bottom bar (D23, D48, D55): Daily verse · Read · Feelings
   (the bar label is "Daily verse"; the tab is Verse of the day)
   Shown on every Full reading screen too (D52): the verse screen (S9), a
   chapter page and Favourites. A tab tap there closes the page and lands
   on that tab; Back returns to where the reader came from.
   Listen is on every verse screen, not in the bar. A Cards tab waits
   for the card collection (*Planned*, D23).

Settings (S10), top to bottom (order by how often readers need it, D62)
├── Language: Phone's language · English · हिन्दी · বাংলা
├── Daily reminder (D59): Remind me once a day [switch, off]
│     on: Time row (7:30 AM default, teal, opens the time picker)
│         + one line: skip 3 days → every other day; after 7 days → stops
│     permission refused: switch stays off + one saffron line
├── Show it on your home screen (D122): [Add] opens the phone's own box; "Added" with a tick
│     once the widget is there; no row where the phone cannot add it
├── Light or dark: Phone · Dark · Light
├── Sanskrit reading: Spoken · Chanted · Off, meaning only   (D39, D42, D104; Spoken default)
├── Listen continuously [switch]   (D93; on by default, D98)
├── Whole-screen picture [switch]   (D123; on by default; hint "While you listen, ... Touch to bring the buttons back")
├── Soft background sound [switch] + volume slider   (shows once a bed exists, D43)
├── Download all audio (D42, D80): "{language} + Sanskrit, about 65 MB" (Sanskrit off: "{language}, about ...", D104) / "Wi-Fi or mobile data." + space used; a tap on mobile data starts it and allows mobile data (D113);
│     running: percentage, progress line, "12 of about 65 MB", Pause · Stop (Paused: Resume · Stop); line lost: "Waiting for the internet: 23%", or "Waiting for Wi-Fi: 23%" when mobile data is not allowed, then it carries on by itself (D115)
├── Reading mode: Simple · Full            (returns to the new home; also on home)
├── Reading path: Every verse · Wisdom path  (+ one-line hint; also on Read/Chapters; Wisdom path is the default for new installs, D45)
├── Advanced → (D80) teal row with a one-line hint and chevron:
│     ├── Download chapter audio on: Wi-Fi only · Wi-Fi + mobile data (+ hint)
│     ├── Open on today's verse each day  [switch, on] (D76)
│     ├── Always show the full Sanskrit  [switch, off]
│     ├── Show the verse in roman letters too  [switch, on; Full view only]
│     ├── Show tips  [switch] (D41, D48)
│     └── Delete downloaded audio (shows space used; only when audio is saved)
├── Show all features now  [switch, debug builds only]
├── Promise line ("Free forever. No ads, no account, no tracking. Reading works offline.", D80)
├── About the texts  → S11
├── Privacy policy  → S12 (D89)
└── Version (D48)
   Guard: test/settings_all_rows_test.dart turns audio on and checks every
   row and this order in en, hi and bn.

Read (S4) and Chapters (S6)
├── Reading path switch: Every verse · Wisdom path
├── Favourites (count)  → S8
└── Chapters 1 to 18  → S7 → verse rows → S9

Verse screen (S9, Full view only) app bar: Back · List or chapter name · Language · A+ · Settings (D46)
```

---

## 4. Shared parts

| Part | Look | Action | Locked |
|---|---|---|---|
| Header button | 56 dp circle, surface fill, thin line edge | see tree above; tooltip and screen-reader label | 56 dp, round (D25) |
| A+ button | glyph by language (A+, अ+, অ+) 20 px over level "1×" 13 px saffron | next text size; pinch on S2, S3 Today, S9 steps up or down (D41) | 4 steps 1 to 1.75 (D21) |
| Translation mode switch | label "Translation mode" + "Tap to switch"; segmented bar Sanskrit · Faithful · Plain · 1922 in English; Sanskrit · Plain in Hindi and Bengali (D51); chosen = teal | sets the mode for every verse, remembered | Word and Everyday hidden until their text exists (D23); a chip shows in a language only when that language has its own text (D51) |
| Picture card | always 2:1, at most 280 dp high, at most 20% of screen height; on short screens (<720 dp) divided by text size; dimmed 15% in dark | none (decorative, has a spoken label) | D26, D29 |
| Sanskrit block | first line only + "Show full verse" / "Show less"; never breaks inside a pada | toggles, remembered (same as the Settings switch) | Sanskrit never hidden (D18) |
| Star | outline / filled saffron | add or remove from Favourites (a group is starred on its first verse) | |
| Share (D60) | outline share icon, muted; small teal spinner while the picture is made | share the verse (or group) as a 1080 x 1920 full-bleed picture (D69; diya and "Shashwat" on the verse number's row, D110) with the verse number, "Read it in the Shashwat app:" and the Play Store link as its message, to the phone's share sheet | left of the star, same row, 48 dp |
| Listen | outlined teal, headphones icon, "Listen"; "Getting audio 45%" while fetching, with a 4 dp teal line filling along the bottom edge (D47); pause icon and "Pause" on a solid teal fill while playing (D68; was Stop, D47); play icon and "Resume" while paused (from the notification, a call or headphones out) | plays Sanskrit then meaning; tap again pauses, once more carries on (D68); keeps playing after leaving the app, with Previous, Pause/Play, Next and a progress bar in the notification and on the lock screen (D47, D92); heard to the end counts as read | 48 dp (56 in the verse screens' one row, D73), same place as before (D23, D42) |
| Colours | teal = tappable or chosen, saffron = brand and the one main button | | light teal #0B6E72, saffron #9A5000, muted #4A6564, contrast 4.5:1 (D23) |
| Width | tablets use the whole window (D109, see Tablet below); a phone held sideways keeps at most 600 dp, centred | | D27, D109 |
| Tap targets / text | at least 48 x 48 dp; supporting text at least 14 px | | D23 (40 older breaks listed in the lock test) |

---

## 5. Screens

### S1 Welcome (first launch, D120)
Only the language is asked. 20 dp side padding, a little above the middle of
the screen, scrolls when the text is too big to fit:
1. "Shashwat" 48 px saffron (title font, shrinks to fit), promise line 16 px
   muted.
2. "Choose your language" 24 px bold, in the phone's language (else English).
3. Three cards, 12 dp apart: English, हिन्दी, বাংলা. Name 24 px bold, "Read and
   listen in English" 16 px muted, each in its own language; teal chevron.
   Radius 20, 1 dp outline; the phone's language has a 2 dp saffron edge.
4. "You can change this any time." 16 px muted, centred.

Tap a card: language and Simple view are saved and today's verse opens. No
back to Welcome. Tablet sideways: name on the left, cards on the right.

### S2 Simple home
Three fixed bands; only the middle one moves.
1. **Header** (stays put): "Shashwat" 28 px bold saffron (shrinks, never
   wraps), date "Wed, 10 Dec" 16 px; right: Language, A+, Settings (56 dp).
2. **Verse pager** (swipe left/right like a page, D25). Each page scrolls
   on its own and fades out at the bottom. Verses lie like sheets (D81):
   the new one slides in over the old one with a 36 dp soft shadow on its
   leading edge, the old one moves a quarter of the way and sinks 3%
   (all verse pagers; flat with Remove animations):
   - On a festival's day only (D118): a card above the label row, radius
     20, 1 dp outline: picture 118 dp wide at the left (gone at big text on a
     short phone), greeting 20 px bold saffron, a line of the Gita 17 px, its
     verse number 16 px teal, a 48 dp cross. All text up to 1.3x with A+.
     Tap opens the verse; the cross folds the card away (260 ms; at once with
     Remove animations) for the day. Tablets upright: under the picture.
   - Label row (36 dp): "Today's verse" or "Verse" (+ "· Wisdom path"),
     17 px saffron. No "Today" button (D55): Previous goes back.
   - Verse number, body size + 6 (26 px at 1x), bold; share icon (D60) then star 30 dp at right.
   - Picture card, radius 20.
   - Meaning (Plain, chosen language) body size + 2 = 22 px at 1x, up to
     38.5 px at 1.75x; translation credit 17 px. While Listen reads it, the
     spoken word sits on a soft saffron tint that slides word to word
     (120 ms) and the words ahead are at 66% (D82; same on every verse
     screen and inside reading groups). Once its line is past 55% of the
     page, the page moves up about a line at a time (1.4 s, soft start and
     end) until the end of the meaning is in view; a scroll by hand always
     wins (D100).
   - Sanskrit (Bengali script for Bengali readers), body size 20 px.
   - "Read the full passage (2.11 to 2.30)" teal link, 48 dp, when the
     verse has a passage and is not its first verse; it goes to the first
     verse, here in Simple view (D44).
3. **Controls** (fixed, under a line):
   - One row (D73): Previous, a 56 dp square arrow (outlined); Listen,
     big quiet button, 56 dp, filling the middle; **Next**, a 56 dp square
     arrow (filled saffron, the one main button). The arrows' names are
     their tooltip and TalkBack label. Disabled at the ends.
   - "Chapters" (teal) → S6 and "Full view" (muted) → S3, 48 dp each,
     under Listen (no padding below: their 48 dp is the room). Big text:
     Full view ends the page (D68).
   - See-through round arrows (36 dp in a 48 dp target) at the picture's
     sides step the verse; they scroll with the picture, are gone where the
     slot folds, and TalkBack skips them (D73).

Moving on with Next or a swipe marks the verse read and saves it as the
last verse. Previous does not mark it read.

Locked: header 56 dp; body 20 px at 1x within 19 to 24 px; Next 56 dp and
the only filled saffron button; Sanskrit present. The label above the
number says "Today's verse", else the chapter's name (D73).

### S3 Full home: Verse of the day tab (D48)
Same frame as S2 (D56, `lib/widgets/verse_frame.dart`): the header is the
same widget and stays put; the verse and the cards under it scroll with
20 dp margins; the one row [Previous] Listen [Next] is pinned under a line
above the bar, same order, sizes and colours as S2's controls (D55, D73):
1. Header (`HomeHeader`, D56): "Shashwat" 28 px saffron, date 16 px;
   Language, A+, Settings 56 dp, top-aligned, 20 dp margins. Pinned.
2. (D55) No "Simple view" chip here: a muted "Simple view" link sits under
   Listen in the pinned controls, where Simple keeps "Full view". With big
   text (app x system text 1.6 or more) or under 720 dp it ends the page
   instead, and at big text under 720 dp the picture slot folds away (the
   picture still shows behind the header and heading) (D68, D71).
3. (D68) No Continue card here: it is at the top of the Read tab (S4).
4. **Daily verse** (no card or border around it, D56; sits on the page as
   on S2):
   - On a festival's day, the card of S2 above the heading, on today's item
     only (D118).
   - Simple's heading (D55): "Today's verse" (or "Verse" after a step), the
     number and a 48 dp star; then the picture, no tag on it. One
     self-contained item a day from `lib/data/daily_verses.dart`; a
     horizontal swipe below the header turns to the next or previous
     item, following the finger (D48). Each item is a page (card, then the
     chapter wheel row) laid over the last like every verse screen (D81).
     No chapter note line.
   - Picture radius 20, 14 dp above and below, as on S2 (D56).
   - Verse text in the chosen mode, S2's size: 22 px at 1x (body + 2),
     line height 1.5; translation credit 17 px, as on S2 (D56).
   - Translation mode switch under the text, no "Tap to switch" (D55).
   - Sanskrit block, S2's size: 20 px x text size (D56).
   - No "Read the verse" button (D55): the verse is already here.
   - After reading: "✓ Read today · Tomorrow: 2.18" (teal). The verse
     counts as read after 8 seconds on the card (D23, D55).
   - "Read the full passage (2.11 to 2.30)" teal link, 17 px, centred (also on S9, D55),
     48 dp, as on S2 → S9 at this verse within the passage (word meanings
     and the star live there).
   - **Pinned controls** (under a line): one row, Previous arrow
     (outlined), Listen (56 dp), **Next** arrow (filled saffron) (D73). They step through
     the daily list; Listen plays the card on screen.
5. Two cards side by side:
   - **Chapter wheel**: 18 spokes, finished = saffron, each spoke fills
     teal as its verses are read; "3 of 18 chapters", "Now: Knowing the
     Self", "4 of 72 verses read", "All chapters and verses ›". Tap → Read
     tab. A newly finished chapter's spoke draws itself once when the
     wheel is wholly on screen: saffron grows from the hub (0.6 s), then
     one ring glow; under 1 s; none with Remove animations (D61).
   - **This week** (gradual reveal): 7 day pills, "4 of 5 days. One more
     keeps the week." Never resets, never scolds.
6. No "Hard day?" row (removed D48: the Feelings tab is the way in).

Bottom bar: Verse of the day · Read · Feelings (3 items, locked D23). It slides down while the reader scrolls down and comes back on any scroll up, at the top or on a new verse, on every Full screen that has it (D73).

### S4 Read tab / S6 Chapters
1. "Chapters" title 24 px saffron in both (D65); S6's app bar holds only Back.
   Under it, in both views, the search box (D85): 56 dp high, rounded,
   teal search icon, hint "Word or verse, like 2.47", × to clear. While
   it holds text, items 2 to 5 give way to a count line ("12 verses",
   or "No verse found...") and results: verse number (teal), the meaning
   around the match with the word tinted saffron (3 lines), chapter name
   (13 px muted). Tap → the verse in the current view (S2 or S9).
2. (Full only, D68) **Continue where you left off · 2.47** card: bookmark
   icon, two lines of the meaning, chevron → S9 at that verse. Simple
   reopens at the last verse, so its Chapters page has none.
3. Reading path switch: Every verse · Wisdom path (D68: was "Full
   reading"), in both views, no hint
   line (the hint stays in Settings) (D45).
4. Favourites card: star, count → S8.
5. Chapters 1 to 18, two lines each (D45): number in a circle, name 18 px
   in the chosen language, verse count 15 px (on the Wisdom path "40 of 72
   verses"). Tap → S7.

### S7 Chapter verse list / S8 Favourites
App bar with back and the chapter name (or "Favourites"). S7 opens with the
chapter note and verse count, 16 px muted (D45), then "Listen to this
chapter" (D93): a 56 dp outlined teal button, 16 dp margins, radius 16,
headphones icon, title 17 px semi-bold, under it "About 22 min · 4.5 MB"
15 px muted (from the audio list; hidden until it is known). Tap opens the
chapter's first verse on the current path and starts Listen playing on,
downloading the whole chapter, mobile data too. One row per verse
or linked group (D10): number (teal, saffron once read; "to 1.30" under a
group), two lines of meaning 16 px, first Sanskrit line 13 px, star if
favourite. Tap → S9, swiping within this list.

### S9 Verse screen
- Full view only (D44); in Simple view a picked verse opens on S2.
- Same frame as Simple home (D46): only the body's Full extras differ.
- **App bar** (70 dp high, every part 14 dp down so the buttons sit
  exactly where S2's do, right margin 20 dp, D56): back; "Shashwat" 28 px
  saffron as on S2 (no date), shrinking only if it must (D73); Language, A+ and Settings as 56 dp round header buttons,
  same as S2 and S3 (D25, D44, D46). No view-switch icon in the bar;
  the "Simple view" link is under Listen (D71).
- **Body** (swipes like S2, each page scrolls): verse heading as on S2
  (label = the list name: passage, feeling, Favourites, else the chapter
  of the verse on screen, changing as you swipe, D73; number 26 px x size, star; number row at least 48 dp) →
  picture (radius 20, D56; see-through arrows at its sides, D73) →
  speaker ("Krishna said:", saffron; Simple view too, D83) → translation mode switch → text
  22 px at 1x like S2 (group verses carry their own small teal numbers) →
  credit 17 px for the 1922 translation only (D73) → Sanskrit 20 px x size like S2 (selectable); 20 dp
  margins; the bottom fades only while there is more below (D56) → roman line 15 px italic
  (if switched on) → "Word meanings" chips (Sanskrit word + meaning).
- **Bottom bar**: same as S2 (D46, D73), under the same line (D56): one
  row, Previous arrow, Listen, Next arrow (filled saffron), all 56 dp.
  Under it the muted "Simple view" link (17 px, 48 dp), as on S3 (D71).
  At big text or on a phone under 720 dp it ends the page instead (D68,
  D71). Tapping it opens Simple on the verse on screen, keeping a list.
  Full's bar slides down while reading down, back on scroll up (D73).
  A swipe that starts on these buttons steps the verse too.
  Under them, Full view's own bar: Verse of the day · Read · Feelings (D52).
- **Swipe range**: from a chapter, Next runs on into the next chapter, as
  on S2 (D46). From a passage, a feeling or Favourites it stays in that
  list. A verse off the reading path is placed by order, so Next carries on
  from it.
- A verse counts as read after 8 seconds on it or when moving forward.

### S5 Feelings
"Feelings" title, intro "Having a hard day? Pick what fits. Each opens
three verses." Eight rows (64 dp, icon, label, the three verse numbers):
Anxious or worried, Before an exam, Grieving a loss, Angry, Overwhelmed,
Lost or unsure, Hurt by someone close, Tired and low. Tap → S9 over those
three. Last: a boxed note "Need to talk to someone now?" (D80). In India
(region IN or India's clock): Tele-MANAS line and two teal outlined 48 dp
buttons "Call 14416" / "Call 1800-891-4416" that open the dialler.
Elsewhere: "Free, confidential helplines in over 100 countries." and one
button "Find a helpline near you" (findahelpline.com). Nothing is sent.

### S10 Settings, S11 About the texts
Settings follows the tree in section 3, Language first because it changes
every label. Mode change returns straight to the new home.
About the texts: short sections (Sanskrit, Faithful and Plain, 1922
translation, Pictures, Audio) and the promise line. The Audio section
credits every voice: Indic Parler, Vagdhenu by Prof. Prathosh A P, and
Nabarun's own voice through IndicF5 (D31, D40).

The Faithful and Plain section ends with the email for corrections; teal
and underlined; a tap opens the mail app, or copies the address if there is
none (D89).

Privacy policy (S12, D89): the same row style and the same page style as
About the texts, in the reader's language, bundled so it opens offline.
The email and findahelpline.com are links, as in S11. The English text
is `store/privacy-policy.md` word for word (test/privacy_policy_test.dart).

### O1 Language sheet
Bottom sheet with a drag handle: three 60 dp buttons, each name in its own
script, 21 px; current one teal. Tap: language changes everywhere, sheet
closes.

### O2 Update banner
Slim bar above every screen: "A new version of Shashwat is ready." [Later]
[Update] → "Downloading the update. Keep reading." → "Update downloaded.
Restart to use it." [Later] [Restart]. Later hides it until next launch.
Never blocks reading. Play builds only.

### O6 Home screen widget (D122)
Outside the app, drawn by Android (`VerseCard.kt`); 4 x 2 when added, resizable
down to 220 x 110 dp.
- **Under 250 dp high**: picture on the left, 36% of the width, full height,
  cropped around its subject like the tablet's; words on the right, centred.
- **From 250 dp high**: picture on top, full width, at most 56% of the height,
  fading into the ground; words below.
- **Words**: diya 18 dp + "Daily verse · 2.47" 13 sp saffron, then the Plain
  meaning, the largest size that fits (at most 18 sp, 22 sp when tall; at least
  13 dp), the phone's own font.
- **Ground**: `Palette.ground`, light or dark as in the app; corners as the
  phone rounds them (16 dp before Android 12).
- **Tap**: opens the verse, like the daily reminder.

### O3 Swipe hint (D30)
First verse shown in S2 or S9: the page peeks a third toward the next
verse and springs back, and a pill at the bottom of the verse area says
"Swipe to see the next verse" (hand icon, 48 dp). Gone for good after the
first swipe, Previous, Next or a tap on it. Not on the last verse. With
"Remove animations" on, the line shows without the motion.

### O4 Living Listen (D123)
Over S2, S3 Today and S9 while Listen sounds and nobody touches the screen.
- **Comes** 3 s after the sound starts, 5 s after the last touch; fades in over
  1.2 s and away in 0.45 s. Status bar stays.
- **Phone upright:** picture from the top edge down to 68% of the height (at
  most 1.3x the width; 54% at the two biggest text sizes), fading into the
  ground colour; words centred below, 4 px larger than on the page (26 px at 1x), following the reader's text
  size. A long verse moves up with the voice, soft edges above and below.
- **Sideways and big tablets:** picture left, up to 58% of the width, words
  right.
- **Words:** the meaning with the spoken word tinted as in D82; in the Sanskrit
  the half-verse being recited is bright, the other half soft.
- **Next verse:** laid on top from the right in 0.5 s (D81), label "Verse 2.48"
  for 3 s. First 3 times: one line "Touch to bring the buttons back".
- **Ground:** the theme's own, dark or light. "Remove animations": still
  picture, no slide.

### O5 First-use hints (D41)
One hint at a time, one per open of the app, never in the first 10 s on
a screen, never while audio plays, never while the swipe hint is up.
- **Text size** (A+): Simple view on the first open, once the swipe hint is
  gone. Full view after 30 s on one verse (S9), or from the third open (S3).
- **Language** (অ A अ): from the second open, S2 or S3.
- **Listen continuously** (D93): above the big Listen button (bubble above
  targets in the lower half, rounded-rectangle ring, scale 1.08), after a
  verse was heard to the end, while the switch is on by default and the
  reader never set it (D98); only where that Listen button plays on (not on
  today's verse in Simple view). Copy: "Listen plays on, verse after verse,
  to the end of the chapter. You can turn this off in Settings."
- **Full view** (D120): on the "Full view" link in Simple view, once, from the
  third day, before any other tip; only for readers who started in Simple view
  by D120 and never opened Full. Its own look: the link's icon 28 dp, "Want to
  go deeper?" 18 px bold, one sentence 16 px regular, up to 440 dp wide. It
  sits above the pinned Previous / Listen / Next row, its pointer over the
  link, with a rounded ring (scale 1.06) around the link. At big text it waits
  for the link to scroll into view and ends when the page moves.
- Look: a teal ring pulses around the button (still ring with "Remove
  animations"), and a bubble with a small pointer sits under the header:
  surface fill, teal 1.5 dp edge, 16 px (19 px in Simple) semi-bold, at
  least 48 dp high, at most 340 dp wide, inside 16 dp screen margins.
- Copy: "Tap here to change the language: English, বাংলা, हिन्दी" and "Tap
  here for bigger text, or spread two fingers on the verse" (Hindi and
  Bengali in the app strings).
- Goes on: using the button, a tap on the bubble, or after 12 s. It never
  opens the language sheet or changes the size by itself. Counts as seen
  once shown. Settings > Advanced, "Show tips" switch (D48, D80) is on while any is still to come; switching it on brings them all back (Full view's only in Simple view). The version ("Version 1.1.x (code NN)") ends main Settings.

### Pinch to resize (D41)
Two fingers on the verse area of S2, S3 Today and S9: spreading by a
quarter steps the text one size up, closing by as much one step down, with a
light tick. Same four steps as A+ (whose label updates), but stops at the
ends instead of wrapping. One finger still swipes, scrolls and taps.

---

## 6. States

| State | What the person sees |
|---|---|
| First launch | Welcome (S1). Today's verse starts at 2.11 (D23). The week starts on the install day. |
| First days in Full | No "This week" card until 3 active days; the wheel card is alone on its row. |
| Empty Favourites | "Tap the star on any verse to keep it here." centred. |
| Chapter with no verses (test builds) | "This chapter's verses are not in this test build yet." |
| Missing translation | "The translation of this verse is being prepared." |
| Fallback | Note under the text: shown in English for now, or another mode shown. |
| Sample data build | "Test build: only a few sample verses..." under the header and in Settings. |
| Offline | Everything works: text, pictures, progress are on the phone. The update banner just doesn't appear. Listen plays downloaded verses; otherwise "Connect once to get this chapter's audio. Reading still works." (D42) |
| Loading | No loading screens: text is bundled. First Listen in a chapter shows "Getting audio NN%" on the button with a line filling along its bottom edge (D47) while that verse (about 140 KB for Sanskrit and meaning) downloads, usually 1 to 2 s; the tapped verse goes ahead of the background chapter download, each verse of a group plays as soon as its two files arrive, and a stalled download (5 s with no data) is retried on a fresh connection, three tries in all (D42, fix after code 21). |
| Low volume | Gentle note "Your volume is low. Turn it up to listen." below 15% media volume. Audio still plays (D42). |
| Dark / light | Follows the phone by default; picture dimmed 15% in dark. |
| Full-bleed picture (D63) | On every verse screen the picture runs edge to edge from the screen top to its 2:1 slot; a soft copy glows through a see-through reading card (93% light, 86% dark) under the text; scrim behind header and heading, never shorter than the header while the page scrolls (D105); then it thins to 60% dark, 65% light, with a soft pool behind the name and date only (D106). Never above 1.5x the picture's pixels (fades at the top on sharp phones, at the sides on wide tablets). Scroll: picture rises at half speed and fades; Remove animations: plain scroll. |
| Big text | 4 steps; picture shrinks on short screens so the meaning starts above the fold (D29). |
| Remove animations | Swipes and buttons jump instead of sliding; hint shows without motion. |
| Phone held sideways | Content 600 dp wide, centred; picture at most 280 dp high (D27). A 7 inch tablet held upright gets the phone layout. |
| Tablet sideways (D109) | From 840 dp wide and at least 540 dp high. Verse screens: picture on the left half, full height, with arrows 10 dp from its sides; the page (header, heading, meaning, Sanskrit in full, Previous / Listen / Next) on the right half. Full's bar is an 88 dp side bar on the left. Chapters and Feelings: list on the left (37%, 320 to 460 dp), the chosen one on the right, outlined teal in the list. Settings and Welcome: two columns. A swipe on the picture turns the verse. |
| Tablet upright (D109) | Over 600 dp wide. The picture first, across the full width, 2:1 and at most 32% of the height; then heading and text on a full-width ground. Bottom bar as on phones; lists at most 680 dp wide, centred. |

---

## 7. Simple vs Full

| | Simple (S2) | Full (S3 to S5) |
|---|---|---|
| For | Elders, casual listeners | Students, daily readers |
| Opens on | Last verse read; today's verse on a new day's first open, with "Continue at" (D76) | Verse of the day tab, Continue card on Read |
| Language | One, the chosen one | Same, plus the 1922 English chip |
| Translation | Plain only | Sanskrit / Faithful / Plain / 1922 in English; Sanskrit / Plain in Hindi and Bengali (D51) |
| Text | Meaning 22 px at 1x, grows with A+ | Same as Simple (D56) |
| Main button | Next (filled saffron, 56 dp) | Same on Verse of the day and S9 (D55) |
| Move | Swipe, Previous, Next on the home | Same on Verse of the day; swipe, Previous, Next on S9 |
| Extra | Chapters, Full view | Wheel, week, Feelings, Read, Favourites |
| Header | Same three 56 dp round buttons | Same |
| Switch | Muted "Full view" link under Listen | Muted "Simple view" link under Listen (D55) |

**Gradual reveal in Full** (`AppState.showRhythm`, `showCards`):
- Day 1: Verse of the day, chapter wheel, bottom bar.
- After 3 active days: "This week" card.
- After 7 days: picture-card collection row (*Planned*: the row and the Cards
  tab return only when the collection and recall game exist, D23).
- Testers: "Show all features now" (debug builds) shows everything.

---

## 8. Listen (built) and planned additions

**Listen** (built, D42; D31, D33; plan: https://claude.ai/artifact/5WBJfAUF3AaSWaMUqyNjxS,
copy in `docs/design/audio-plan.html`)
- Same in Simple and Full: one Listen button under Previous and Next.
- Tap: check volume (gentle note if low) → if the verse is on the phone,
  play at once → else fetch that verse (about 70 KB) and play → then fetch
  the rest of the chapter in the background as 2 chapter packs (D74), on
  Wi-Fi only; on mobile data just the next 3 verses (D77). A tap while
  "Getting audio" stops it (D77).
- Plays the Sanskrit (Aryan's spoken reading by default, Vagdhenu chant
  if chosen in Settings, D39) then the meaning (Indic Parler for English and
  Hindi; Nabarun's own cloned voice for Bengali, D40). With Sanskrit
  reading "Off, meaning only" just the meaning is read and downloaded, with
  1 s between pages when playing on (D104).
- Re-recorded audio (D107): saved files that changed are replaced when the
  app opens on Wi-Fi, with nothing shown; offline the old take plays.
- Offline with nothing downloaded: "Connect once to get this chapter's
  audio. Reading still works."
- Settings: "Download all audio" (Wi-Fi or mobile data, D113,
  with size, Pause and Stop, D80; the bar is solid teal for
  what is done and pale for the rest, D96); "Delete downloaded audio" in
  Settings > Advanced. On mobile data a tap gets the next 3 verses, with a
  one-time note (D80).
  The percentage counts files already on the phone from the start, so a
  download stopped by closing the app resumes where it got to (D70).
  A lost connection makes it wait and carry on by itself (D115).
- Settings with a screen reader: every control is its own stop with its own
  name, headings are no buttons (D116).
- Verse numbers in lists (D114): one line always; the column is 52 dp at
  normal text and grows with the phone's text size to at most 84 dp.
- Playing on (D93, built for code 43): with the Settings switch on, or
  from "Listen to this chapter", a page heard to the end turns the screen to
  the next page (the D81 slide) and plays it; the tanpura runs on without a
  gap and covers a slow download; it follows the reading path; stops at the
  chapter's end unless a timer runs (then it crosses chapters), or at the end
  of a list (Feelings, Favourites); the Daily verse, and today's verse in
  Simple view, play on for 5 minutes into what Next shows, with a timer
  sheet of 5/10/15/30/60 min and no chapter end (D101). The verse playing always finishes; the
  tanpura fades out over 3 s. Moving to another verse while playing on
  continues from there with the same timer; paused, it stays paused there.
  Without a connection it waits on its verse for up to 1 minute, then ends
  there with the "Connect once" note (D102). Switched off in Settings, it
  ends after the verse playing.
- Playing-on button (D93): same size and place as Listen. Left part:
  pause icon + time left ("18 min"), solid teal (outlined while paused),
  the session's progress as a 4 dp line along the bottom edge; tap pauses.
  Right part behind a divider: a 48 dp moon that opens a bottom sheet
  "When should Listen stop?" with big rows: at the end of the chapter
  (default), in 15 / 30 / 60 minutes, and the note "The verse playing always
  finishes, then the tanpura fades out." One tap picks and closes; the sheet
  scrolls on small phones; the timer is forgotten when Listen stops. The
  phone's player keeps D92's per-verse bar; its second line reads "18 min
  left · Shashwat" during a session (his pick A, 23 Dec).
- Time left: file sizes from the manifest times seconds per byte (learned
  from the files played, about 32 kbit/s before), plus the gaps.
- Listen and Cards return to the Full bottom bar when they work (D23).
- Storage on Cloudflare R2 (D42, bucket created 10 Dec). One private bucket,
  behind the free Worker `shashwat-audio` on workers.dev (signed requests only),
  `shashwat-audio`, Standard class only (free tier, D36):
  ```
  shashwat-audio/
  └── v1/
      ├── manifest.json            every file: [size, first 16 hex of SHA-256]; "bed" names the background file
      ├── sa-spoken/CC/C.V.opus    Aryan, spoken Sanskrit (default)
      ├── sa-chant/CC/C.V.opus     Vagdhenu chant (Settings option)
      ├── en/CC/C.V.opus           English meaning
      ├── hi/CC/C.V.opus           Hindi meaning
      ├── bn/CC/C.V.opus           Bengali meaning
      └── bed/tanpura.opus         background drone (D43)
  ```
  CC is the two-digit chapter, C.V the verse id: `v1/en/02/2.47.opus`.
  The app reads `manifest.json` first, checks every download against it,
  and keeps the same paths on the phone (D31). A full re-render goes under
  `v2/`, so files already on phones never break.
- Listening to a verse to the end counts as reading it.

**Other planned UI** (from the plan, not yet decided in detail):
picture-card collection and recall game. No Word or Everyday mode (D117).
Built since the plan: daily reminder (D59) and share as a picture (D60).

---

## 9. How to keep this current
- Change a screen → update its section in 5, and 2 or 3 if a route or menu
  moved. Change a locked size → also D-entry + `design_lock_test.dart`.
- New screen → add a row to section 1 and a node to the map.
- Then refresh the visual flow map (link at the top; D34). Its pictures
  are the light, normal-phone goldens from `test/goldens/`.

## Simple / Full parity (D48, after code 25)
Every interaction that exists in Simple view behaves the same in Full view:
Previous / Next slide the page (never fade in place), a swipe works anywhere
on the page, a step rebuilds only the verse (no app-wide rebuild), and
"Remove animations" makes every step a jump. `test/simple_full_parity_test.dart`
checks the cost and the swipe on Simple home, Full Verse of the day and the
verse screen; add any new verse-stepping screen to its list.
Swipes chain (D54): a flick or Next tap during a slide moves on one past
it, like a photo gallery, on all three screens (`test/swipe_chain_test.dart`).

## Screen map (D52, after code 27)
Every way into a verse is listed in `test/screen_map_test.dart` and walked
in both views and all three languages. In Full view each one must open the
verse screen with the bar, Previous/Next, Listen and the header, Back must
land on the screen it came from (with the bar), and a tab tap must close the
verse. In Simple view each one must land on Simple home with its Chapters
row. Add any new entry point or screen to that registry.
