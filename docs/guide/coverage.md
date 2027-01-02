# Coverage: everything in the app, and its lesson

Every screen, state, file, text, saved value and decision, with the lesson that
explains it. `python3 tools/guide/check.py` fails if something in the code or in
DECISIONS.md is missing here.

## Screens and their states
| Screen or state | Lesson |
|---|---|
| Welcome: languages | [1](01-first-launch.md) |
| Simple home: normal, first and last verse, inside a passage | [5](05-the-verse-screen.md), [6](06-swiping.md), [7](07-chapters-and-paths.md) |
| Simple home on a new day, with Continue | [4](04-daily-verse.md) |
| Full, Daily verse: today, another day, read, wheel, week | [4](04-daily-verse.md), [17](17-progress.md) |
| Full, Read tab; Simple, Chapters page | [7](07-chapters-and-paths.md) |
| Search: by number, by word, nothing found | [13](13-search.md) |
| Chapter page: read and unread, linked verses, stars | [7](07-chapters-and-paths.md) |
| Favourites: with verses, empty | [14](14-favourites.md) |
| Full verse page: from a chapter, passage, feeling, favourites | [5](05-the-verse-screen.md), [7](07-chapters-and-paths.md) |
| Linked verses on one page | [5](05-the-verse-screen.md) |
| Feelings: eight feelings; helpline in India, elsewhere | [16](16-feelings-and-help.md) |
| Language list | [8](08-languages-and-translations.md) |
| Settings, every row | [19](19-settings.md) |
| Reminder: off, on, blocked by the phone | [18](18-reminder.md) |
| Download all: ready, running, paused, done, some failed, no internet, phone full | [12](12-player-and-downloads.md) |
| Advanced, with and without audio to delete | [19](19-settings.md), [12](12-player-and-downloads.md) |
| About the texts | [19](19-settings.md) |
| Privacy policy | [21](21-privacy.md) |
| Listen button: ready, getting audio, playing, paused | [11](11-listen.md) |
| Listen playing on: time left, session line, moon, sleep timer sheet, tip | [11](11-listen.md) |
| Chapter page: Listen to this chapter, minutes and size | [7](07-chapters-and-paths.md), [11](11-listen.md) |
| Phone's player while playing on: time left on its second line | [12](12-player-and-downloads.md) |
| Listen messages: low volume, offline, mobile data, failed, part missing | [11](11-listen.md) |
| Words lighting up | [11](11-listen.md) |
| Phone player: shade, lock screen, headphones | [12](12-player-and-downloads.md) |
| Share: making, sent, failed | [15](15-share.md) |
| Tips: swipe, text size, language, Full view | [20](20-tips-and-updates.md), [6](06-swiping.md) |
| Update bar: ready, downloading, restart | [20](20-tips-and-updates.md) |
| Dark mode, big text, short phone, tablet, no animations, TalkBack | [9](09-text-size-and-comfort.md), [6](06-swiping.md) |
| Back, from every screen | [2](02-map-of-the-app.md) |
| Switching view, from every screen | [3](03-simple-and-full.md) |

## Files in lib/
| File | Lesson |
|---|---|
| `main.dart` | [Owner 3](owner-3-where-things-live.md) |
| `app.dart` | [Owner 3](owner-3-where-things-live.md), [9](09-text-size-and-comfort.md) |
| `theme.dart` | [9](09-text-size-and-comfort.md) |
| `audio/audio_config.dart` | [Owner 3](owner-3-where-things-live.md) |
| `audio/audio_store.dart` | [12](12-player-and-downloads.md), [Owner 3](owner-3-where-things-live.md) |
| `audio/device_checks.dart` | [11](11-listen.md), [12](12-player-and-downloads.md) |
| `audio/listen_controller.dart` | [11](11-listen.md), [12](12-player-and-downloads.md) |
| `audio/media_session.dart` | [12](12-player-and-downloads.md) |
| `audio/opus_length.dart` | [12](12-player-and-downloads.md) |
| `audio/player_art.dart` | [12](12-player-and-downloads.md) |
| `audio/word_times.dart` | [11](11-listen.md) |
| `data/card_images.dart` | [10](10-pictures.md) |
| `data/chapter_notes.dart` | [7](07-chapters-and-paths.md) |
| `data/daily_verses.dart` | [4](04-daily-verse.md) |
| `data/eighteen_days.dart` | [7](07-chapters-and-paths.md), [Owner 3](owner-3-where-things-live.md) |
| `data/festivals.dart` | [4](04-daily-verse.md), [Owner 4](owner-4-not-built-and-unchecked.md) |
| D119. New features for 2027: three picked, Learn by heart skipped | [Owner 4](owner-4-not-built-and-unchecked.md) |
| `data/models.dart` | [5](05-the-verse-screen.md), [Owner 3](owner-3-where-things-live.md) |
| `data/mural_images.dart` | [10](10-pictures.md) |
| `data/picture_crops.dart` | [9](09-text-size-and-comfort.md), [10](10-pictures.md) |
| `data/region.dart` | [4](04-daily-verse.md) |
| `data/verse_library.dart` | [7](07-chapters-and-paths.md) |
| `data/verse_text.dart` | [8](08-languages-and-translations.md) |
| `reminder/reminder.dart` | [18](18-reminder.md) |
| `screens/about_texts_screen.dart` | [19](19-settings.md) |
| `screens/advanced_screen.dart` | [19](19-settings.md) |
| `screens/eighteen_days_screen.dart` | [7](07-chapters-and-paths.md) |
| `screens/feelings_screen.dart` | [16](16-feelings-and-help.md) |
| `screens/full_home.dart` | [4](04-daily-verse.md), [2](02-map-of-the-app.md) |
| `screens/privacy_screen.dart` | [21](21-privacy.md) |
| `screens/read_screen.dart` | [7](07-chapters-and-paths.md), [13](13-search.md), [14](14-favourites.md) |
| `screens/settings_screen.dart` | [19](19-settings.md) |
| `screens/simple_home.dart` | [5](05-the-verse-screen.md), [4](04-daily-verse.md) |
| `screens/verse_screen.dart` | [5](05-the-verse-screen.md) |
| `screens/welcome_screen.dart` | [1](01-first-launch.md) |
| `search/verse_search.dart` | [13](13-search.md) |
| `share/share_card.dart` | [15](15-share.md) |
| `state/app_state.dart` | [Owner 3](owner-3-where-things-live.md), [21](21-privacy.md) |
| `state/scope.dart` | [Owner 3](owner-3-where-things-live.md) |
| `update/update_banner.dart` | [20](20-tips-and-updates.md) |
| `widgets/audio_settings.dart` | [12](12-player-and-downloads.md), [19](19-settings.md) |
| `widgets/bleed.dart` | [10](10-pictures.md) |
| `widgets/chapter_wheel.dart` | [17](17-progress.md) |
| `widgets/choice_row.dart` | [19](19-settings.md) |
| `widgets/festival_card.dart` | [4](04-daily-verse.md) |
| `widgets/first_use_hints.dart` | [20](20-tips-and-updates.md) |
| `widgets/follow_spoken.dart` | [11](11-listen.md) |
| `widgets/full_nav_bar.dart` | [2](02-map-of-the-app.md), [5](05-the-verse-screen.md) |
| `widgets/info_section.dart` | [19](19-settings.md) |
| `widgets/l10n_ext.dart` | [8](08-languages-and-translations.md) |
| `widgets/language_picker.dart` | [8](08-languages-and-translations.md) |
| `widgets/listen_button.dart` | [11](11-listen.md) |
| `widgets/mode_switch.dart` | [8](08-languages-and-translations.md) |
| `widgets/picture_card.dart` | [10](10-pictures.md) |
| `widgets/pinch_text_size.dart` | [9](09-text-size-and-comfort.md) |
| `widgets/readable_width.dart` | [9](09-text-size-and-comfort.md) |
| `widgets/reading_controls.dart` | [5](05-the-verse-screen.md), [6](06-swiping.md) |
| `widgets/reminder_settings.dart` | [18](18-reminder.md) |
| `widgets/sanskrit_text.dart` | [5](05-the-verse-screen.md) |
| `widgets/screen_shape.dart` | [9](09-text-size-and-comfort.md) |
| `widgets/scroll_fade.dart` | [10](10-pictures.md) |
| `widgets/side_picture.dart` | [9](09-text-size-and-comfort.md) |
| `widgets/spoken_text.dart` | [11](11-listen.md) |
| `widgets/swipe_effect.dart` | [6](06-swiping.md) |
| `widgets/swipe_hint.dart` | [6](06-swiping.md) |
| `widgets/verse_frame.dart` | [5](05-the-verse-screen.md), [9](09-text-size-and-comfort.md) |
| `widgets/weekly_rhythm.dart` | [17](17-progress.md) |

## Texts on screen
By their name in `lib/l10n/app_en.arb`. The last row is texts no reader sees.

| Texts | Lesson |
|---|---|
| `welcomeTitle`, `welcomeSimpleTitle`, `welcomeFullTitle`, `welcomeChangeLater` | [1](01-first-launch.md) |
| `appName`, `navToday`, `navRead`, `navFeelings`, `settings`, `chaptersButton` | [2](02-map-of-the-app.md) |
| `switchToSimple`, `switchToFull`, `settingsMode` | [3](03-simple-and-full.md) |
| `todayLabel`, `verseLabel`, `readToday`, `tomorrowVerse`, `continueAt` | [4](04-daily-verse.md) |
| `greetNetaji`, `greetRepublicDay`, `greetSaraswatiPuja`, `greetShivaratri`, `greetHoli`, `greetRamNavami`, `greetJanmashtami`, `greetDurgaPuja`, `greetVijayaDashami`, `greetDiwali`, `greetGitaJayanti` | [4](04-daily-verse.md) |
| `verseTitle`, `verseRange`, `verseRangeEnd`, `previousVerse`, `nextVerse`, `speakerArjuna`, `speakerKrishna`, `speakerSanjaya`, `speakerDhritarashtra`, `showFullVerse`, `showLessVerse` | [5](05-the-verse-screen.md) |
| `swipeHint` | [6](06-swiping.md) |
| `chapterTitle`, `chapterVerses`, `chapterVersesOf`, `readFullPassage`, `passageTitle`, `pathLabel`, `pathFull`, `pathWisdom`, `pathFullHint`, `pathWisdomHint`, `continueWhere`, `daysTitle`, `daysCardText`, `daysStart`, `daysDayOf`, `daysDay`, `daysListen`, `daysAll`, `daysOneDone`, `daysDone`, `daysReady`, `daysDayDone`, `daysGoTo`, `daysAllDone`, `daysStop`, `daysStopped`, `daysAgain`, `daysFinishTitle`, `daysFinishText`, `daysShare`, `daysShareText`, `daysEveryVerse` | [7](07-chapters-and-paths.md) |
| `languageLabel`, `phoneLanguage`, `translationMode`, `modeSanskrit`, `modeFaithful`, `modePlain`, `modeClassic`, `translationCredit` | [8](08-languages-and-translations.md) |
| `textSizeLevel`, `themeLabel`, `themePhone`, `themeDark`, `themeLight` | [9](09-text-size-and-comfort.md) |
| `pictureLabel` | [10](10-pictures.md) |
| `listen`, `listenLoadingPercent`, `listenPause`, `listenResume`, `lowVolume`, `audioOffline`, `audioFailed`, `audioPartial`, `mobileDataNote`, `sanskritAudio`, `sanskritSpoken`, `sanskritChant`, `sanskritOff`, `bedOn`, `bedOnHint`, `bedVolume`, `listenContinuously`, `listenContinuouslyHint`, `minutesLeft`, `sleepTimerTitle`, `stopAtChapterEnd`, `stopInMinutes`, `stopInHour`, `stopSheetNote`, `listenChapter`, `listenChapterAbout`, `hintListenOn` | [11](11-listen.md) |
| `playerAppLine`, `playerMinutesLeft`, `downloadAll`, `downloadAllHint`, `downloadAllSize`, `downloadAllSizeMeaning`, `downloadOnMobile`, `downloadWaiting`, `downloadWaitingWifi`, `downloadAnyNetwork`, `downloadNeedsInternet`, `downloadingAudio`, `downloadedOf`, `downloadPause`, `downloadResume`, `downloadStop`, `downloadPaused`, `downloadComplete`, `downloadSomeMissing`, `audioSpaceUsed`, `deleteAudio`, `audioDeleted`, `downloadOnLabel`, `networkWifiOnly`, `networkMobile`, `networkHint` | [12](12-player-and-downloads.md) |
| `searchHint`, `searchOneVerse`, `searchNone`, `clearSearch` | [13](13-search.md) |
| `favourites`, `addFavourite`, `removeFavourite`, `favouritesEmpty` | [14](14-favourites.md) |
| `shareVerse`, `shareTitle`, `shareAppLine`, `shareFailed` | [15](15-share.md) |
| `feelingsIntro`, `feelAnxious`, `feelExam`, `feelGrieving`, `feelAngry`, `feelOverwhelmed`, `feelLost`, `feelHurt`, `feelTired`, `helplineTitle`, `helplineIndia`, `callNumber`, `helplineWorld`, `findHelpline`, `opensHelplineSite` | [16](16-feelings-and-help.md) |
| `chaptersDone`, `chaptersWord`, `nowChapter`, `chapterWheelLabel`, `versesReadOf`, `thisWeek`, `rhythmDays`, `rhythmNeed`, `weekDayKept`, `weekDayOpen` | [17](17-progress.md) |
| `reminderLabel`, `reminderSwitch`, `reminderHint`, `reminderTime`, `reminderRule`, `reminderAction`, `reminderBlocked` | [18](18-reminder.md) |
| `advancedTitle`, `advancedHint`, `todayEachDay`, `todayEachDayHint`, `alwaysFullSanskrit`, `alwaysFullSanskritHint`, `showRoman`, `showRomanHint`, `showTipsAgain`, `showTipsAgainHint`, `promiseLine`, `appVersion`, `aboutTexts`, `aboutSanskritTitle`, `aboutSanskritBody`, `aboutOursTitle`, `aboutOursBody`, `aboutClassicTitle`, `aboutClassicBody`, `aboutPicturesTitle`, `aboutPicturesBody`, `aboutAudioTitle`, `aboutAudioBody`, `addressCopied` | [19](19-settings.md) |
| `hintLanguage`, `hintTextSize`, `hintFullViewTitle`, `hintFullViewBody`, `updateAvailable`, `updateNow`, `updateLater`, `updateDownloading`, `updateReady`, `updateRestart` | [20](20-tips-and-updates.md) |
| `privacyTitle`, `privacyIntroTitle`, `privacyIntroBody`, `privacyCollectTitle`, `privacyCollectBody`, `privacyPhoneTitle`, `privacyPhoneBody`, `privacyListenTitle`, `privacyListenBody`, `privacyUpdatesTitle`, `privacyUpdatesBody`, `privacyLinksTitle`, `privacyLinksBody`, `privacyReminderTitle`, `privacyReminderBody`, `privacyChildrenTitle`, `privacyChildrenBody`, `privacyChangesTitle`, `privacyChangesBody`, `privacyContactTitle`, `privacyContactBody` | [21](21-privacy.md) |
| `navListen`, `navCards`, `modeWord`, `modeEveryday`, `listenSoon`, `cardsCount`, `cardsRecallSoon`, `audioSoon`, `noTranslationYet`, `fallbackEnglish`, `fallbackMode`, `wordsNotReady`, `chapterNotBundled`, `textBigger`, `revealAll`, `revealAllHint`, `sampleNotice`, `sourcesTitle`, `sanskritHeading`, `romanHeading`, `wordMeanings`, `meaningHeading`, `groupNote`, `helplineBody`, `hardDay`, `tipsWillShow`, `listenLoading` | [Owner 4](owner-4-not-built-and-unchecked.md) |

## Values saved on the phone
| Value | Lesson |
|---|---|
| `mode` | [3](03-simple-and-full.md), [Owner 3](owner-3-where-things-live.md) |
| `language` | [8](08-languages-and-translations.md), [Owner 3](owner-3-where-things-live.md) |
| `theme` | [9](09-text-size-and-comfort.md), [Owner 3](owner-3-where-things-live.md) |
| `text_step` | [9](09-text-size-and-comfort.md), [Owner 3](owner-3-where-things-live.md) |
| `translation_mode` | [8](08-languages-and-translations.md), [Owner 3](owner-3-where-things-live.md) |
| `reading_path` | [7](07-chapters-and-paths.md), [Owner 3](owner-3-where-things-live.md) |
| `today_each_day`, `simple_day` | [4](04-daily-verse.md), [Owner 3](owner-3-where-things-live.md) |
| `full_sanskrit`, `show_roman` | [5](05-the-verse-screen.md), [19](19-settings.md), [Owner 3](owner-3-where-things-live.md) |
| `mobile_data`, `mobile_note_seen` | [12](12-player-and-downloads.md), [Owner 3](owner-3-where-things-live.md) |
| `sanskrit_voice`, `bed_on`, `bed_volume` | [11](11-listen.md), [Owner 3](owner-3-where-things-live.md) |
| `listen_continuously`, `listen_on_reset`, `listened_count` | [11](11-listen.md), [Owner 3](owner-3-where-things-live.md) |
| `reminder_on`, `reminder_minutes` | [18](18-reminder.md), [Owner 3](owner-3-where-things-live.md) |
| `last_verse` | [6](06-swiping.md), [Owner 3](owner-3-where-things-live.md) |
| `favourites` | [14](14-favourites.md), [Owner 3](owner-3-where-things-live.md) |
| `read_verses` | [5](05-the-verse-screen.md), [17](17-progress.md), [Owner 3](owner-3-where-things-live.md) |
| `active_days`, `first_launch` | [17](17-progress.md), [Owner 3](owner-3-where-things-live.md) |
| `days18_on`, `days18_read`, `days18_wheel` | [7](07-chapters-and-paths.md), [Owner 3](owner-3-where-things-live.md) |
| `festival_closed` | [4](04-daily-verse.md), [Owner 3](owner-3-where-things-live.md) |
| `opens`, `hints_seen`, `full_view_tip` | [20](20-tips-and-updates.md), [Owner 3](owner-3-where-things-live.md) |
| `swipe_hint_seen` | [6](06-swiping.md), [Owner 3](owner-3-where-things-live.md) |
| `wheel_seen_full`, `wheel_seen_wisdom` | [17](17-progress.md), [Owner 3](owner-3-where-things-live.md) |
| `reveal_all` | [Owner 4](owner-4-not-built-and-unchecked.md) |

## Decisions
From [DECISIONS.md](../DECISIONS.md). D58 was never used. D84 (header buttons kept as they are)
has no entry there yet.

| Decision | Lesson |
|---|---|
| D1. App name: Shashwat | [Owner 1](owner-1-why.md) |
| D2. Framework: Flutter | [Owner 3](owner-3-where-things-live.md) |
| D3. Launch languages: English, Hindi, Bengali | [8](08-languages-and-translations.md) |
| D4. Manusmriti: not in v1 | [Owner 4](owner-4-not-built-and-unchecked.md) |
| D5. Translations: own work and public domain only | [8](08-languages-and-translations.md), [Owner 1](owner-1-why.md) |
| D6. Google Play developer account | [Owner 3](owner-3-where-things-live.md) |
| D7. Source of truth: this repo | [Owner 3](owner-3-where-things-live.md) |
| D8. English translation style | [8](08-languages-and-translations.md) |
| D9. Two reading paths | [7](07-chapters-and-paths.md) |
| D10. Reading groups | [5](05-the-verse-screen.md) |
| D11. App id: in.shashwat.gita | [Owner 1](owner-1-why.md) |
| D12. App created in Play Console | [Owner 3](owner-3-where-things-live.md) |
| D13. Release signing and Play bundle builds | [Owner 3](owner-3-where-things-live.md) |
| D14. Play store setup and content declarations | [Owner 3](owner-3-where-things-live.md) |
| D15. Closed test on Google Play | [Owner 2](owner-2-releases.md) |
| D16. Emulator tests on GitHub Actions | [Owner 2](owner-2-releases.md) |
| D17. Fixes from the first phone test | [Owner 1](owner-1-why.md) |
| D18. Meaning-first verse layout | [5](05-the-verse-screen.md), [Owner 1](owner-1-why.md) |
| D19. In-app update banner | [20](20-tips-and-updates.md) |
| D20. Automatic upload to the closed test | [Owner 2](owner-2-releases.md) |
| D21. Second phone test: reading where you left off | [4](04-daily-verse.md), [9](09-text-size-and-comfort.md), [14](14-favourites.md) |
| D22. Hindi and Bengali translations written by Claude | [8](08-languages-and-translations.md) |
| D23. UX review panel changes | [16](16-feelings-and-help.md), [5](05-the-verse-screen.md) |
| D24. Play pre-launch checks and integrity | [Owner 2](owner-2-releases.md) |
| D25. Same round header buttons in both views; fluid swipe | [6](06-swiping.md), [Owner 1](owner-1-why.md) |
| D26. Picture-card style and prompt pack | [10](10-pictures.md) |
| D27. UI guard: approved design can't change by accident | [Owner 2](owner-2-releases.md) |
| D28. A new version name for every Play build | [Owner 2](owner-2-releases.md) |
| D29. ChatGPT review fixes: reading groups, full passage, big text | [5](05-the-verse-screen.md), [7](07-chapters-and-paths.md) |
| D30. One-time swipe hint on the verse screen | [6](06-swiping.md) |
| D31. Listen-mode audio: voices and delivery | [12](12-player-and-downloads.md), [Owner 1](owner-1-why.md) |
| D32. Release notes with every build | [Owner 2](owner-2-releases.md) |
| D33. First audio release: all 700 verses, rendered on Hugging Face | [11](11-listen.md) |
| D34. UI design document | [Owner 2](owner-2-releases.md) |
| D35. Bengali voice: a cloned Kolkata voice | [Owner 1](owner-1-why.md) |
| D36. Audio hosting limits checked | [Owner 1](owner-1-why.md) |
| D37. Spend fewer GitHub Actions minutes | [Owner 2](owner-2-releases.md) |
| D38. Audio loudness gate | [Owner 2](owner-2-releases.md) |
| D39. Spoken Sanskrit by default, chant as an option | [11](11-listen.md) |
| D40. Bengali voice: Nabarun's own voice with IndicF5 | [11](11-listen.md), [Owner 1](owner-1-why.md) |
| D41. First-use tips and pinch to resize | [20](20-tips-and-updates.md), [9](09-text-size-and-comfort.md) |
| D42. Listen works: private audio behind a free Worker | [12](12-player-and-downloads.md), [Owner 3](owner-3-where-things-live.md) |
| D43. Background sound: tanpura drone | [11](11-listen.md) |
| D44. Two views only: one verse screen per view | [3](03-simple-and-full.md) |
| D45. Simpler Chapters list; Wisdom path is the default | [7](07-chapters-and-paths.md) |
| D46. One verse screen: Full view's verse page uses Simple's frame | [3](03-simple-and-full.md), [5](05-the-verse-screen.md) |
| D47. Listen: progress line, and playing on after leaving the app | [12](12-player-and-downloads.md) |
| D48. Verse of the day, tips switch, version in Settings | [4](04-daily-verse.md) |
| D49. Docs kept current by checks, not memory | [Owner 2](owner-2-releases.md) |
| D50. Quality standard from Nabarun's skills | [Owner 1](owner-1-why.md) |
| D51. Every translation chip follows the chosen language | [8](08-languages-and-translations.md) |
| D52. Full view keeps its bar on every reading screen | [2](02-map-of-the-app.md) |
| D53. The emulator robot: tap every button before a release | [Owner 2](owner-2-releases.md) |
| D54. Swipes chain like a photo gallery | [6](06-swiping.md) |
| D55. One look for every verse screen; no buttons that repeat it | [5](05-the-verse-screen.md), [Owner 1](owner-1-why.md) |
| D56. One frame for every verse screen | [3](03-simple-and-full.md) |
| D57. Reviews must catch what Nabarun catches | [Owner 2](owner-2-releases.md) |
| D59. Daily reminder | [18](18-reminder.md) |
| D60. Share a verse as a picture | [15](15-share.md) |
| D61. A finished chapter's spoke draws itself | [17](17-progress.md) |
| D62. Settings ordered by how often readers need them | [19](19-settings.md) |
| D63. Full-bleed pictures | [10](10-pictures.md) |
| D64. The translation switch stays under the meaning | [8](08-languages-and-translations.md), [Owner 1](owner-1-why.md) |
| D65. One Chapters title in both views | [7](07-chapters-and-paths.md), [Owner 1](owner-1-why.md) |
| D66. Google Play only; no F-Droid | [Owner 1](owner-1-why.md) |
| D67. The repo is public | [Owner 3](owner-3-where-things-live.md) |
| D68. More room for the meaning; Pause; Continue on Read | [9](09-text-size-and-comfort.md), [11](11-listen.md) |
| D69. Shared verse picture: full bleed, 9:16 | [15](15-share.md) |
| D70. Bengali digits drawn from Noto Sans Bengali; download resumes its percentage | [8](08-languages-and-translations.md), [Owner 1](owner-1-why.md) |
| D71. "Simple view" under Listen on every verse screen | [3](03-simple-and-full.md) |
| D72. Keep the 20 dp side margins; make Previous/Next lighter | [Owner 1](owner-1-why.md) |
| D73. One row of verse controls, arrows on the picture, bar hides while reading | [5](05-the-verse-screen.md) |
| D74. Audio in chapter packs, file list once a day | [12](12-player-and-downloads.md), [Owner 1](owner-1-why.md) |
| D75. The same verse of the day for everyone | [4](04-daily-verse.md) |
| D76. Simple view opens on today's verse each new day | [4](04-daily-verse.md) |
| D77. Bug fixes from the 18 Dec code review | [12](12-player-and-downloads.md), [18](18-reminder.md) |
| D78. The view switch keeps the verse on screen | [3](03-simple-and-full.md) |
| D79. No dimming while verses slide | [6](06-swiping.md), [Owner 1](owner-1-why.md) |
| D80. Review pictures built: downloads, Settings > Advanced, helpline | [19](19-settings.md), [12](12-player-and-downloads.md), [16](16-feelings-and-help.md) |
| D81. Verses laid on top like pages | [6](06-swiping.md) |
| D82. Words light up as Listen reads them | [11](11-listen.md) |
| D83. Speaker on its own line in Simple view too, with a colon; small review fixes | [5](05-the-verse-screen.md) |
| D85. Verse search on the Chapters page | [13](13-search.md) |
| D86. Performance over features | [Owner 1](owner-1-why.md) |
| D87. Back goes home, and the robot checks Back and dead taps | [2](02-map-of-the-app.md) |
| D88. The app never picks a verse that can hurt on its own | [16](16-feelings-and-help.md), [4](04-daily-verse.md) |
| D89. Privacy policy inside the app | [21](21-privacy.md) |
| D90. The phone's Listen player must be proven on a release build | [12](12-player-and-downloads.md), [Owner 2](owner-2-releases.md) |
| D91. The phone's Listen player looks like Shashwat | [12](12-player-and-downloads.md) |
| D92. The phone's Listen player: a moving bar, Previous and Next | [12](12-player-and-downloads.md), [Owner 1](owner-1-why.md) |
| D93. Continuous listening, with a sleep timer | [11](11-listen.md), [12](12-player-and-downloads.md), [19](19-settings.md) |
| D94. Every change also goes into the manual | [Owner 2](owner-2-releases.md) |
| D95. Manual stays exhaustive; the readers' help page is separate | [Owner 4](owner-4-not-built-and-unchecked.md) |
| D96. The "Download all audio" bar shows what is done | [12](12-player-and-downloads.md) |
| D97. Listen keeps Android's protection during a call | [12](12-player-and-downloads.md) |
| D98. "Listen continuously" is on by default | [11](11-listen.md), [19](19-settings.md), [20](20-tips-and-updates.md) |
| D99. "Listen continuously" switched on once for everyone | [11](11-listen.md) |
| D100. The page follows the word being read | [11](11-listen.md) |
| D101. The daily verse plays on for 5 minutes | [11](11-listen.md), [19](19-settings.md), [20](20-tips-and-updates.md) |
| D102. Listen never leaves the reader behind | [11](11-listen.md) |
| D103. Every Bengali verse lights up | [11](11-listen.md) |
| D104. Listen can leave the Sanskrit out | [11](11-listen.md), [12](12-player-and-downloads.md), [19](19-settings.md) |
| D105. The header stays readable while the page scrolls | [10](10-pictures.md) |
| D106. A see-through band behind the header while scrolling | [10](10-pictures.md) |
| D107. Re-recorded audio replaces the saved one | [12](12-player-and-downloads.md), [Owner 3](owner-3-where-things-live.md) |
| D108. The Bengali meanings recorded again | [11](11-listen.md), [Owner 2](owner-2-releases.md) |
| D109. A layout for 10 and 11-inch tablets | [9](09-text-size-and-comfort.md), [Owner 4](owner-4-not-built-and-unchecked.md) |
| D110. A shared verse carries a link to the app | [15](15-share.md) |
| D111. Listen after the sleep timer goes on to the next verse | [11](11-listen.md), [owner 4](owner-4-not-built-and-unchecked.md) |
| D112. Every app version keeps its own recordings | [Owner 1](owner-1-why.md), [Owner 2](owner-2-releases.md), [Owner 3](owner-3-where-things-live.md) |
| D113. Download all works on mobile data | [12](12-player-and-downloads.md), [22](22-troubleshooting.md) |
| D114. Verse numbers in the lists stay on one line | [9](09-text-size-and-comfort.md) |
| D115. Download all carries on after a lost connection | [12](12-player-and-downloads.md), [22](22-troubleshooting.md) |
| D116. Settings controls stand alone for a screen reader | [9](09-text-size-and-comfort.md) |
| D117. No Everyday translation and no word meanings | [Owner 4](owner-4-not-built-and-unchecked.md) |
| D118. A small card greets readers on festivals | [4](04-daily-verse.md), [Owner 4](owner-4-not-built-and-unchecked.md) |
| D120. The first open asks only for the language | [1](01-first-launch.md), [3](03-simple-and-full.md), [20](20-tips-and-updates.md) |
| D121. The Gita in 18 days | [7](07-chapters-and-paths.md), [4](04-daily-verse.md), [17](17-progress.md) |
