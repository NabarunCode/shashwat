// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Shashwat';

  @override
  String get playerAppLine => 'Shashwat · Bhagavad Gita';

  @override
  String get welcomeTitle => 'How would you like to read?';

  @override
  String get welcomeSimpleTitle => 'Simple';

  @override
  String get welcomeSimpleBody =>
      'Big text, one language. Just Listen, Previous and Next.';

  @override
  String get welcomeFullTitle => 'Full';

  @override
  String get welcomeFullBody =>
      'Translation modes, the chapter wheel and more, shown a little at a time.';

  @override
  String get welcomeChangeLater => 'You can change this any time in Settings.';

  @override
  String get languageLabel => 'Language';

  @override
  String get navToday => 'Daily verse';

  @override
  String get navRead => 'Read';

  @override
  String get navListen => 'Listen';

  @override
  String get navCards => 'Cards';

  @override
  String get navFeelings => 'Feelings';

  @override
  String get translationMode => 'Translation mode';

  @override
  String get modeSanskrit => 'Sanskrit';

  @override
  String get modeWord => 'Word';

  @override
  String get modeFaithful => 'Faithful';

  @override
  String get modePlain => 'Plain';

  @override
  String get modeEveryday => 'Everyday';

  @override
  String get listenSoon => 'Listen · coming soon';

  @override
  String get listen => 'Listen';

  @override
  String chaptersDone(String done, String total) {
    return '$done of $total';
  }

  @override
  String get chaptersWord => 'chapters';

  @override
  String nowChapter(String name) {
    return 'Now: $name';
  }

  @override
  String chapterWheelLabel(int done) {
    return 'Chapter wheel: $done of 18 chapters finished';
  }

  @override
  String get thisWeek => 'This week';

  @override
  String rhythmDays(String done) {
    return '$done of 5';
  }

  @override
  String rhythmNeed(int left, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'days. $count more keep the week.',
      one: 'days. One more keeps the week.',
      zero: 'days. This week is kept.',
    );
    return '$_temp0';
  }

  @override
  String cardsCount(String count, String total) {
    return '$count of $total picture cards';
  }

  @override
  String get cardsRecallSoon => 'Recall game coming soon';

  @override
  String get audioSoon =>
      'Audio is coming soon. It will download one chapter at a time.';

  @override
  String get noTranslationYet =>
      'The translation of this verse is being prepared.';

  @override
  String get fallbackEnglish =>
      'Translation into your language is in progress, so this is shown in English for now.';

  @override
  String get fallbackMode =>
      'This mode is not ready for this verse yet, so another is shown.';

  @override
  String get wordsNotReady =>
      'Word meanings for this verse are being prepared.';

  @override
  String get speakerArjuna => 'Arjuna said:';

  @override
  String get speakerKrishna => 'Krishna said:';

  @override
  String get speakerSanjaya => 'Sanjaya said:';

  @override
  String get speakerDhritarashtra => 'Dhritarashtra said:';

  @override
  String verseTitle(String id) {
    return 'Verse $id';
  }

  @override
  String chapterTitle(String number) {
    return 'Chapter $number';
  }

  @override
  String chapterVerses(String count) {
    return '$count verses';
  }

  @override
  String get chapterNotBundled =>
      'This chapter\'s verses are not in this test build yet.';

  @override
  String get previousVerse => 'Previous';

  @override
  String get nextVerse => 'Next';

  @override
  String readFullPassage(String start, String end) {
    return 'Read the full passage ($start to $end)';
  }

  @override
  String passageTitle(String start, String end) {
    return 'Reading $start to $end';
  }

  @override
  String get textBigger => 'Change text size';

  @override
  String get todayLabel => 'Today\'s verse';

  @override
  String get greetNetaji => 'Netaji Jayanti';

  @override
  String get greetRepublicDay => 'Happy Republic Day';

  @override
  String get greetSaraswatiPuja => 'Happy Saraswati Puja';

  @override
  String get greetShivaratri => 'Happy Maha Shivaratri';

  @override
  String get greetHoli => 'Happy Holi';

  @override
  String get greetRamNavami => 'Happy Ram Navami';

  @override
  String get greetJanmashtami => 'Happy Janmashtami';

  @override
  String get greetDurgaPuja => 'Happy Durga Puja';

  @override
  String get greetVijayaDashami => 'Happy Vijaya Dashami';

  @override
  String get greetDiwali => 'Happy Diwali';

  @override
  String get greetGitaJayanti => 'Happy Gita Jayanti';

  @override
  String get verseLabel => 'Verse';

  @override
  String get settings => 'Settings';

  @override
  String get settingsMode => 'View';

  @override
  String get phoneLanguage => 'Phone\'s language';

  @override
  String get revealAll => 'Show all features now';

  @override
  String get revealAllHint =>
      'For testers. Normally the rhythm appears after 3 days and cards after a week.';

  @override
  String get sampleNotice =>
      'Test build: only a few sample verses. Translations are unreviewed drafts.';

  @override
  String get sourcesTitle => 'Sources and licences';

  @override
  String get sanskritHeading => 'Sanskrit';

  @override
  String get romanHeading => 'Roman letters';

  @override
  String get wordMeanings => 'Word meanings';

  @override
  String get meaningHeading => 'Meaning';

  @override
  String pictureLabel(String id) {
    return 'Picture card for verse $id';
  }

  @override
  String get promiseLine =>
      'Free forever. No ads, no account, no tracking. Reading works offline.';

  @override
  String translationCredit(String name) {
    return 'Translation: $name';
  }

  @override
  String get switchToSimple => 'Simple view';

  @override
  String get switchToFull => 'Full view';

  @override
  String verseRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String verseRangeEnd(String end) {
    return 'to $end';
  }

  @override
  String groupNote(String range) {
    return 'Read together: $range';
  }

  @override
  String get themeLabel => 'Light or dark';

  @override
  String get themePhone => 'Phone';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get pathLabel => 'Reading path';

  @override
  String get pathFull => 'Every verse';

  @override
  String get pathWisdom => 'Wisdom path';

  @override
  String get pathFullHint => 'Every verse, in order, with the story around it.';

  @override
  String get pathWisdomHint =>
      'The core of the Gita, without the scene-setting. A shorter read.';

  @override
  String chapterVersesOf(String shown, String total) {
    return '$shown of $total verses';
  }

  @override
  String get showFullVerse => 'Show full verse';

  @override
  String get showLessVerse => 'Show less';

  @override
  String get alwaysFullSanskrit => 'Always show the full Sanskrit';

  @override
  String get alwaysFullSanskritHint =>
      'Otherwise the meaning comes first and the Sanskrit shows one line.';

  @override
  String get updateAvailable => 'A new version of Shashwat is ready.';

  @override
  String get updateNow => 'Update';

  @override
  String get updateLater => 'Later';

  @override
  String get updateDownloading => 'Downloading the update. Keep reading.';

  @override
  String get updateReady => 'Update downloaded. Restart to use it.';

  @override
  String get updateRestart => 'Restart';

  @override
  String textSizeLevel(String level) {
    return 'Text size $level. Tap to change.';
  }

  @override
  String continueAt(String id) {
    return 'Continue at $id';
  }

  @override
  String get continueWhere => 'Continue where you left off';

  @override
  String get favourites => 'Favourites';

  @override
  String get addFavourite => 'Add to favourites';

  @override
  String get removeFavourite => 'Remove from favourites';

  @override
  String get favouritesEmpty => 'Tap the star on any verse to keep it here.';

  @override
  String get swipeHint => 'Swipe to see the next verse';

  @override
  String get feelingsIntro =>
      'Having a hard day? Pick what fits. Each opens three verses.';

  @override
  String get feelAnxious => 'Anxious or worried';

  @override
  String get feelGrieving => 'Grieving a loss';

  @override
  String get feelAngry => 'Angry';

  @override
  String get feelOverwhelmed => 'Overwhelmed';

  @override
  String get feelLost => 'Lost or unsure';

  @override
  String get feelTired => 'Tired and low';

  @override
  String get helplineTitle => 'Need to talk to someone now?';

  @override
  String get helplineBody =>
      'Tele-MANAS, India\'s free mental health helpline, is open 24 hours: 14416 or 1800-891-4416.';

  @override
  String get hardDay => 'Hard day? Find a verse';

  @override
  String get aboutTexts => 'About the texts';

  @override
  String get aboutSanskritTitle => 'Sanskrit';

  @override
  String get aboutSanskritBody =>
      'The Sanskrit text is from the Gita Supersite, IIT Kanpur, checked against a second edition. It is ancient and free for everyone. The Bengali script and roman letters are made from it by this app.';

  @override
  String get aboutOursTitle => 'Faithful and Plain';

  @override
  String get aboutOursBody =>
      'Our own translation, written from the Sanskrit for this app and free for anyone to reuse. It is a draft, now being reviewed by a Sanskrit scholar. Found a mistake? Write to shashwatgitaapp@gmail.com.';

  @override
  String get aboutClassicTitle => '1922 translation';

  @override
  String get aboutClassicBody =>
      'Annie Besant\'s English translation, Madras, 1922. It is in the public domain.';

  @override
  String get aboutPicturesTitle => 'Pictures';

  @override
  String get aboutPicturesBody =>
      'Picture cards for the best-known verses, and a picture of each chapter\'s speaker for the rest. Made with open image models (Apache 2.0) and checked by hand. Krishna is shown only through symbols, such as the flute.';

  @override
  String get readToday => 'Read today';

  @override
  String tomorrowVerse(String id) {
    return 'Tomorrow: $id';
  }

  @override
  String versesReadOf(String done, String total) {
    return '$done of $total verses read';
  }

  @override
  String weekDayKept(String day) {
    return '$day: read';
  }

  @override
  String weekDayOpen(String day) {
    return '$day: not yet';
  }

  @override
  String get welcomeNotSure => 'Not sure? Start with Simple.';

  @override
  String get modeClassic => '1922';

  @override
  String get showRoman => 'Show the verse in roman letters too';

  @override
  String get showRomanHint =>
      'A line under the Sanskrit, to help with pronunciation.';

  @override
  String get chaptersButton => 'Chapters';

  @override
  String get feelExam => 'Before an exam';

  @override
  String get feelHurt => 'Hurt by someone close';

  @override
  String get hintLanguage =>
      'Tap here to change the language: English, বাংলা, हिन्दी';

  @override
  String get hintTextSize =>
      'Tap here for bigger text, or spread two fingers on the verse';

  @override
  String get showTipsAgain => 'Show tips';

  @override
  String get showTipsAgainHint =>
      'Small hints for swiping, language and text size. Turns off by itself once you have seen them all.';

  @override
  String get tipsWillShow => 'Tips will show again.';

  @override
  String get listenLoading => 'Getting audio';

  @override
  String listenLoadingPercent(String percent) {
    return 'Getting audio $percent%';
  }

  @override
  String get listenPause => 'Pause';

  @override
  String get listenResume => 'Resume';

  @override
  String get lowVolume => 'Your volume is low. Turn it up to listen.';

  @override
  String get audioOffline =>
      'Connect once to get this chapter\'s audio. Reading still works.';

  @override
  String get audioFailed =>
      'Audio could not load just now. Please try again later.';

  @override
  String get audioPartial =>
      'Part of this verse\'s audio isn\'t ready yet. The rest will play.';

  @override
  String get sanskritAudio => 'Sanskrit reading';

  @override
  String get sanskritSpoken => 'Spoken';

  @override
  String get sanskritChant => 'Chanted';

  @override
  String get sanskritOff => 'Off, meaning only';

  @override
  String get bedOn => 'Soft background sound';

  @override
  String get bedOnHint => 'Plays quietly under the voice.';

  @override
  String get bedVolume => 'Background volume';

  @override
  String get downloadAll => 'Download all audio';

  @override
  String get downloadAllHint => 'For listening offline.';

  @override
  String get downloadNeedsInternet =>
      'Connect to the internet to download all audio.';

  @override
  String get deleteAudio => 'Delete downloaded audio';

  @override
  String get audioDeleted => 'Downloaded audio deleted.';

  @override
  String downloadingAudio(String percent) {
    return 'Downloading audio: $percent%';
  }

  @override
  String audioSpaceUsed(String size) {
    return 'Using $size on this phone';
  }

  @override
  String get aboutAudioTitle => 'Audio';

  @override
  String get aboutAudioBody =>
      'The voices are made by computer from our own text, then checked by ear. Spoken Sanskrit, English and Hindi: Indic Parler-TTS by AI4Bharat (Apache 2.0). Sanskrit chant: Vagdhenu by Prof. Prathosh A P, IISc, in his own voice (Apache 2.0). Bengali: the app maker\'s own voice, through IndicF5 by AI4Bharat (MIT).';

  @override
  String appVersion(String name, String code) {
    return 'Version $name (code $code)';
  }

  @override
  String get reminderLabel => 'Daily reminder';

  @override
  String get reminderSwitch => 'Remind me once a day';

  @override
  String get reminderHint => 'Today\'s verse arrives as a notification.';

  @override
  String get reminderTime => 'Time';

  @override
  String get reminderRule =>
      'If you skip 3 days, it comes every other day. After 7 days, it stops.';

  @override
  String get reminderAction => 'Read';

  @override
  String get reminderBlocked =>
      'Notifications are off for Shashwat. Turn them on in your phone\'s settings.';

  @override
  String get shareFailed => 'Could not share. Please try again.';

  @override
  String get shareVerse => 'Share';

  @override
  String get shareAppLine => 'Read it in the Shashwat app:';

  @override
  String shareTitle(String id) {
    return 'Bhagavad Gita $id';
  }

  @override
  String downloadAllSizeMeaning(String language, String size) {
    return '$language, about $size';
  }

  @override
  String downloadAllSize(String language, String size) {
    return '$language + Sanskrit, about $size';
  }

  @override
  String get downloadOnMobile =>
      'Downloading on mobile data. You can change this under Advanced.';

  @override
  String get downloadAnyNetwork => 'Wi-Fi or mobile data.';

  @override
  String downloadedOf(String done, String total) {
    return '$done of about $total';
  }

  @override
  String get downloadPause => 'Pause';

  @override
  String get downloadResume => 'Resume';

  @override
  String get downloadStop => 'Stop';

  @override
  String downloadWaiting(String percent) {
    return 'Waiting for the internet: $percent%';
  }

  @override
  String downloadWaitingWifi(String percent) {
    return 'Waiting for Wi-Fi: $percent%';
  }

  @override
  String downloadPaused(String percent) {
    return 'Paused: $percent%';
  }

  @override
  String get downloadComplete => 'All audio is on this phone now.';

  @override
  String downloadSomeMissing(String count) {
    return '$count files could not be downloaded. Tap Download all audio to try again.';
  }

  @override
  String get advancedTitle => 'Advanced';

  @override
  String get advancedHint => 'Mobile data, Sanskrit lines, tips, delete audio';

  @override
  String get downloadOnLabel => 'Download chapter audio on';

  @override
  String get networkWifiOnly => 'Wi-Fi only';

  @override
  String get networkMobile => 'Wi-Fi + mobile data';

  @override
  String get networkHint =>
      'On mobile data, Listen always gets the verse you tap and the next 3. Whole chapters wait for Wi-Fi unless you pick mobile data.';

  @override
  String get todayEachDay => 'Open on today\'s verse each day';

  @override
  String get todayEachDayHint =>
      'Simple view: a new day starts on today\'s verse, with a link back to where you were.';

  @override
  String get mobileDataNote =>
      'On mobile data, Listen gets the next 3 verses. Whole chapters wait for Wi-Fi.';

  @override
  String get helplineIndia =>
      'Tele-MANAS, India\'s free mental health helpline, open 24 hours.';

  @override
  String callNumber(String number) {
    return 'Call $number';
  }

  @override
  String get helplineWorld =>
      'Free, confidential helplines in over 100 countries.';

  @override
  String get findHelpline => 'Find a helpline near you';

  @override
  String get opensHelplineSite => 'Opens findahelpline.com';

  @override
  String get searchHint => 'Word or verse, like 2.47';

  @override
  String get searchOneVerse => '1 verse';

  @override
  String get searchNone =>
      'No verse found. Try another word, or a verse number like 2.47';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get privacyTitle => 'Privacy policy';

  @override
  String get privacyIntroTitle => 'Shashwat: Bhagavad Gita Daily';

  @override
  String get privacyIntroBody =>
      'Last updated: 22 December 2026\n\nShashwat is a free Bhagavad Gita app for Android, published on Google Play by Shashwat App. It has no account, no ads, no analytics and no tracking. This page explains what that means.';

  @override
  String get privacyCollectTitle => 'What we collect';

  @override
  String get privacyCollectBody =>
      'We collect no personal data. We do not sell or share any, and there is nothing to sign up for.';

  @override
  String get privacyPhoneTitle => 'What stays on your phone';

  @override
  String get privacyPhoneBody =>
      'Your settings, reading progress, favourites, reminder time and downloaded audio are saved only on your phone. Words you type in search stay on your phone too. We cannot see any of it. Uninstalling the app or clearing its storage deletes it all.';

  @override
  String get privacyListenTitle => 'Listen';

  @override
  String get privacyListenBody =>
      'Reading works offline. When you use Listen or Download all audio, the app downloads audio files from our own server, which runs on Cloudflare. The request names the file, not you. Like any website, Cloudflare receives your IP address in order to send the file. We keep no logs of these requests and never use them to identify you.';

  @override
  String get privacyUpdatesTitle => 'App updates';

  @override
  String get privacyUpdatesBody =>
      'The app asks Google Play on your phone whether a newer version is ready. Google handles this under its own privacy policy.';

  @override
  String get privacyLinksTitle => 'Helplines and sharing';

  @override
  String get privacyLinksBody =>
      'The helpline buttons in Feelings open your phone\'s dialer or the website findahelpline.com, which has its own privacy policy. Sharing a verse sends a picture only when you choose to, and only to the app you pick. We are not told about either.';

  @override
  String get privacyReminderTitle => 'Daily reminder';

  @override
  String get privacyReminderBody =>
      'If you turn on the daily reminder, your phone schedules it by itself. Nothing is sent anywhere.';

  @override
  String get privacyChildrenTitle => 'Children';

  @override
  String get privacyChildrenBody =>
      'The app collects no personal data from anyone, including children.';

  @override
  String get privacyChangesTitle => 'Changes to this policy';

  @override
  String get privacyChangesBody =>
      'If this policy changes, we will update this page and the date at the top.';

  @override
  String get privacyContactTitle => 'Contact';

  @override
  String get privacyContactBody =>
      'Questions about privacy: shashwatgitaapp@gmail.com. If you write to us, we use your email address only to reply. Ask us at any time and we will delete your message.';

  @override
  String get addressCopied => 'Address copied';

  @override
  String get listenContinuously => 'Listen continuously';

  @override
  String get listenContinuouslyHint =>
      'Plays on, verse after verse: to the end of the chapter, or for 5 minutes from the daily verse. Off: one verse each time.';

  @override
  String minutesLeft(String minutes) {
    return '$minutes min';
  }

  @override
  String get sleepTimerTitle => 'When should Listen stop?';

  @override
  String get stopAtChapterEnd => 'At the end of the chapter';

  @override
  String stopInMinutes(String minutes) {
    return 'In $minutes minutes';
  }

  @override
  String get stopInHour => 'In 1 hour';

  @override
  String get stopSheetNote =>
      'The verse playing always finishes, then the tanpura fades out.';

  @override
  String get listenChapter => 'Listen to this chapter';

  @override
  String listenChapterAbout(String minutes, String size) {
    return 'About $minutes min · $size';
  }

  @override
  String get hintListenOn =>
      'Listen plays on, verse after verse. You can turn this off in Settings.';

  @override
  String playerMinutesLeft(String minutes) {
    return '$minutes min left · Shashwat';
  }

  @override
  String get daysTitle => 'The Gita in 18 days';

  @override
  String get daysCardText =>
      'One chapter a day, its key verses only. A few minutes.';

  @override
  String get daysStart => 'Start day 1';

  @override
  String daysDayOf(String day) {
    return 'Day $day of 18';
  }

  @override
  String daysDay(String day) {
    return 'Day $day';
  }

  @override
  String daysListen(String day) {
    return 'Listen to day $day';
  }

  @override
  String get daysAll => 'See all 18 days';

  @override
  String get daysOneDone => '1 day done';

  @override
  String daysDone(String count) {
    return '$count days done';
  }

  @override
  String daysReady(String day) {
    return 'Day $day is ready whenever you are.';
  }

  @override
  String daysDayDone(String day) {
    return 'Day $day done';
  }

  @override
  String daysGoTo(String day) {
    return 'Go to day $day';
  }

  @override
  String get daysAllDone => 'All 18 days done';

  @override
  String get daysStop => 'Stop for now';

  @override
  String get daysStopped =>
      'Your days are kept. Come back any time from Chapters.';

  @override
  String get daysAgain => 'Start again from day 1';

  @override
  String get daysFinishTitle => 'You have walked through the whole Gita';

  @override
  String get daysFinishText => '18 chapters, in your own time.';

  @override
  String get daysShare => 'Share';

  @override
  String get daysShareText =>
      'I have walked through the whole Gita, one chapter at a time.';

  @override
  String get daysEveryVerse => 'Read every verse next';
}
