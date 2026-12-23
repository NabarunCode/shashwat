# Manual work in progress (handover, 23 Dec 2026)

Branch `claude/guide-pictures`, no PR. For the thread writing the full manual.

## Pictures
- `docs/guide/*.png`: screens with no UI-guard golden, rendered by
  `test/zz_guide_shots_test.dart` (scratch; delete before any PR or rename).
  Run: `flutter test test/zz_guide_shots_test.dart --update-goldens`.
  Checked by eye: `chapter-list.png` shows chapter 2's verse list.
  Not yet looked at: `chapters-simple.png`, `about.png`, `privacy.png`.
- The language sheet shot failed: the tap on `LanguageButton` did not open
  the sheet (picture showed Simple home), so it was deleted. Try tapping the
  `HeaderButton` inside it or calling `showLanguageSheet`.
- Light normal goldens already in `test/goldens/` (link these): welcome,
  simple, full, verse (en/hi/bn), read, feelings, settings, hints
  (language, verse swipe), listen-loading, listen-paused.

## Inventory facts found so far (from code on main, 09f51f2..0cfea3e)
- 218 strings in app_en.arb. Not used anywhere in lib/ (leftovers):
  navListen, navCards, listenSoon, cardsCount, cardsRecallSoon, audioSoon,
  textBigger, sourcesTitle, sanskritHeading, romanHeading, meaningHeading,
  groupNote, helplineBody, hardDay, tipsWillShow, listenLoading.
- Saved on the phone (SharedPreferences, app_state.dart), with defaults:
  mode, language (null = phone), theme (phone), text_step (0 = 1x),
  translation_mode, reading_path (Wisdom for new installs, D45),
  last_verse, favourites, read_verses, active_days, first_launch, opens,
  simple_day, today_each_day (on), full_sanskrit (off), show_roman (on),
  mobile_data (off), mobile_note_seen, sanskrit_voice (spoken),
  bed_on (on), bed_volume (1.0, range 0.1 to 1), reminder_on (off),
  reminder_minutes (7:30), swipe_hint_seen, hints_seen, reveal_all (debug).
  Plus audio files under app storage `v1/...`, an index and manifest copy.
- Listen (listen_controller.dart): per verse Sanskrit then meaning, 0.5 s
  gap; page files first, 3 at a time; a file waits at most 25 s; first use
  waits at most 4 s for the file list; list refreshed at most once a minute
  on Listen, once a day otherwise (D74); low-volume note below 15%; Wi-Fi:
  whole chapter in the background from the page forward, wrapping;
  mobile data: next 3 verses only unless Advanced allows mobile data (D80),
  one-time note; listening to the end marks verses read; a new page,
  swipe or step stops Listen (verse_screen, simple_home, full_home).
- Downloads (audio_store.dart): connect and stall limits 5 s, 3 attempts
  (300/600 ms back-off), checksum + temp file + rename, chapter packs
  when 2+ files of a chapter are missing, Download all: chosen Sanskrit +
  language, Pause keeps place, Stop clears bar, files kept; "N files could
  not be downloaded" message; Delete downloaded audio.
- Phone player (media_session.dart, on main): Pause/Play/Stop, headset
  button pauses, title "Verse 2.47", line "Shashwat · Bhagavad Gita", the
  verse picture; swiping the app away stops Listen. PR 94 adds time played,
  a moving bar, Previous and Next.
- Hints (app_state.dart): no hint in the first 10 s of an open, one hint
  per open, never while audio plays; swipe hint separate (D30).
- Gradual reveal: "This week" after 3 active days (showRhythm); showCards
  exists but no card UI is built.
