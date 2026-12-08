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
      'Translation modes, word meanings, the chapter wheel and more, shown a little at a time.';

  @override
  String get welcomeChangeLater => 'You can change this any time in Settings.';

  @override
  String get languageLabel => 'Language';

  @override
  String get navToday => 'Today';

  @override
  String get navRead => 'Read';

  @override
  String get navListen => 'Listen';

  @override
  String get navCards => 'Cards';

  @override
  String get navFeelings => 'Feelings';

  @override
  String todayBadge(String id) {
    return 'Today · $id';
  }

  @override
  String get translationMode => 'Translation mode';

  @override
  String get tapToSwitch => 'Tap to switch';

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
  String get readTheVerse => 'Read the verse';

  @override
  String continueReading(String start, String end) {
    return 'Continue the reading: $start to $end';
  }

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
  String rhythmNeed(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'days. $left more keep the week.',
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
      'Audio arrives with chapter downloads in a later build.';

  @override
  String get comingSoon => 'On its way in a later build.';

  @override
  String get noTranslationYet =>
      'The translation of this verse is being prepared.';

  @override
  String get fallbackEnglish =>
      'Not ready in your language yet, so shown in English.';

  @override
  String get fallbackMode =>
      'This mode is not ready for this verse yet, so another is shown.';

  @override
  String get wordsNotReady =>
      'Word meanings for this verse are being prepared.';

  @override
  String get speakerArjuna => 'Arjuna said';

  @override
  String get speakerKrishna => 'Krishna said';

  @override
  String get speakerSanjaya => 'Sanjaya said';

  @override
  String get speakerDhritarashtra => 'Dhritarashtra said';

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
  String get verseLabel => 'Verse';

  @override
  String get backToToday => 'Back to today\'s verse';

  @override
  String get settings => 'Settings';

  @override
  String get settingsMode => 'How the app looks';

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
      'Free forever. No ads, no account, no tracking. Works offline.';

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
  String get pathFull => 'Full reading';

  @override
  String get pathWisdom => 'Wisdom path';

  @override
  String get pathFullHint => 'Every verse, in order, with the story around it.';

  @override
  String get pathWisdomHint =>
      'Only the verses that teach, in order. A shorter read.';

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
  String get browseVerses => 'All chapters and verses';

  @override
  String get swipeHint => 'Swipe left or right for the next or previous verse.';
}
