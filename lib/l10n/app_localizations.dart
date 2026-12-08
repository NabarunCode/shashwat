import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Shashwat'**
  String get appName;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'How would you like to read?'**
  String get welcomeTitle;

  /// No description provided for @welcomeSimpleTitle.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get welcomeSimpleTitle;

  /// No description provided for @welcomeSimpleBody.
  ///
  /// In en, this message translates to:
  /// **'Big text, one language. Just Listen, Previous and Next.'**
  String get welcomeSimpleBody;

  /// No description provided for @welcomeFullTitle.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get welcomeFullTitle;

  /// No description provided for @welcomeFullBody.
  ///
  /// In en, this message translates to:
  /// **'Translation modes, word meanings, the chapter wheel and more, shown a little at a time.'**
  String get welcomeFullBody;

  /// No description provided for @welcomeChangeLater.
  ///
  /// In en, this message translates to:
  /// **'You can change this any time in Settings.'**
  String get welcomeChangeLater;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get navRead;

  /// No description provided for @navListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get navListen;

  /// No description provided for @navCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get navCards;

  /// No description provided for @navFeelings.
  ///
  /// In en, this message translates to:
  /// **'Feelings'**
  String get navFeelings;

  /// No description provided for @todayBadge.
  ///
  /// In en, this message translates to:
  /// **'Today · {id}'**
  String todayBadge(String id);

  /// No description provided for @translationMode.
  ///
  /// In en, this message translates to:
  /// **'Translation mode'**
  String get translationMode;

  /// No description provided for @tapToSwitch.
  ///
  /// In en, this message translates to:
  /// **'Tap to switch'**
  String get tapToSwitch;

  /// No description provided for @modeSanskrit.
  ///
  /// In en, this message translates to:
  /// **'Sanskrit'**
  String get modeSanskrit;

  /// No description provided for @modeWord.
  ///
  /// In en, this message translates to:
  /// **'Word'**
  String get modeWord;

  /// No description provided for @modeFaithful.
  ///
  /// In en, this message translates to:
  /// **'Faithful'**
  String get modeFaithful;

  /// No description provided for @modePlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get modePlain;

  /// No description provided for @modeEveryday.
  ///
  /// In en, this message translates to:
  /// **'Everyday'**
  String get modeEveryday;

  /// No description provided for @listenSoon.
  ///
  /// In en, this message translates to:
  /// **'Listen · coming soon'**
  String get listenSoon;

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @readTheVerse.
  ///
  /// In en, this message translates to:
  /// **'Read the verse'**
  String get readTheVerse;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue the reading: {start} to {end}'**
  String continueReading(String start, String end);

  /// No description provided for @chaptersDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String chaptersDone(String done, String total);

  /// No description provided for @chaptersWord.
  ///
  /// In en, this message translates to:
  /// **'chapters'**
  String get chaptersWord;

  /// No description provided for @nowChapter.
  ///
  /// In en, this message translates to:
  /// **'Now: {name}'**
  String nowChapter(String name);

  /// No description provided for @chapterWheelLabel.
  ///
  /// In en, this message translates to:
  /// **'Chapter wheel: {done} of 18 chapters finished'**
  String chapterWheelLabel(int done);

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeek;

  /// No description provided for @rhythmDays.
  ///
  /// In en, this message translates to:
  /// **'{done} of 5'**
  String rhythmDays(String done);

  /// No description provided for @rhythmNeed.
  ///
  /// In en, this message translates to:
  /// **'{left, plural, =0{days. This week is kept.} =1{days. One more keeps the week.} other{days. {left} more keep the week.}}'**
  String rhythmNeed(int left);

  /// No description provided for @cardsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} picture cards'**
  String cardsCount(String count, String total);

  /// No description provided for @cardsRecallSoon.
  ///
  /// In en, this message translates to:
  /// **'Recall game coming soon'**
  String get cardsRecallSoon;

  /// No description provided for @audioSoon.
  ///
  /// In en, this message translates to:
  /// **'Audio arrives with chapter downloads in a later build.'**
  String get audioSoon;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'On its way in a later build.'**
  String get comingSoon;

  /// No description provided for @noTranslationYet.
  ///
  /// In en, this message translates to:
  /// **'The translation of this verse is being prepared.'**
  String get noTranslationYet;

  /// No description provided for @fallbackEnglish.
  ///
  /// In en, this message translates to:
  /// **'Not ready in your language yet, so shown in English.'**
  String get fallbackEnglish;

  /// No description provided for @fallbackMode.
  ///
  /// In en, this message translates to:
  /// **'This mode is not ready for this verse yet, so another is shown.'**
  String get fallbackMode;

  /// No description provided for @wordsNotReady.
  ///
  /// In en, this message translates to:
  /// **'Word meanings for this verse are being prepared.'**
  String get wordsNotReady;

  /// No description provided for @speakerArjuna.
  ///
  /// In en, this message translates to:
  /// **'Arjuna said'**
  String get speakerArjuna;

  /// No description provided for @speakerKrishna.
  ///
  /// In en, this message translates to:
  /// **'Krishna said'**
  String get speakerKrishna;

  /// No description provided for @speakerSanjaya.
  ///
  /// In en, this message translates to:
  /// **'Sanjaya said'**
  String get speakerSanjaya;

  /// No description provided for @speakerDhritarashtra.
  ///
  /// In en, this message translates to:
  /// **'Dhritarashtra said'**
  String get speakerDhritarashtra;

  /// No description provided for @verseTitle.
  ///
  /// In en, this message translates to:
  /// **'Verse {id}'**
  String verseTitle(String id);

  /// No description provided for @chapterTitle.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String chapterTitle(String number);

  /// No description provided for @chapterVerses.
  ///
  /// In en, this message translates to:
  /// **'{count} verses'**
  String chapterVerses(String count);

  /// No description provided for @chapterNotBundled.
  ///
  /// In en, this message translates to:
  /// **'This chapter\'s verses are not in this test build yet.'**
  String get chapterNotBundled;

  /// No description provided for @previousVerse.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousVerse;

  /// No description provided for @nextVerse.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextVerse;

  /// No description provided for @readFullPassage.
  ///
  /// In en, this message translates to:
  /// **'Read the full passage ({start} to {end})'**
  String readFullPassage(String start, String end);

  /// No description provided for @passageTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading {start} to {end}'**
  String passageTitle(String start, String end);

  /// No description provided for @textBigger.
  ///
  /// In en, this message translates to:
  /// **'Change text size'**
  String get textBigger;

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today\'s verse'**
  String get todayLabel;

  /// No description provided for @verseLabel.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get verseLabel;

  /// No description provided for @backToToday.
  ///
  /// In en, this message translates to:
  /// **'Back to today\'s verse'**
  String get backToToday;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsMode.
  ///
  /// In en, this message translates to:
  /// **'How the app looks'**
  String get settingsMode;

  /// No description provided for @phoneLanguage.
  ///
  /// In en, this message translates to:
  /// **'Phone\'s language'**
  String get phoneLanguage;

  /// No description provided for @revealAll.
  ///
  /// In en, this message translates to:
  /// **'Show all features now'**
  String get revealAll;

  /// No description provided for @revealAllHint.
  ///
  /// In en, this message translates to:
  /// **'For testers. Normally the rhythm appears after 3 days and cards after a week.'**
  String get revealAllHint;

  /// No description provided for @sampleNotice.
  ///
  /// In en, this message translates to:
  /// **'Test build: only a few sample verses. Translations are unreviewed drafts.'**
  String get sampleNotice;

  /// No description provided for @sourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sources and licences'**
  String get sourcesTitle;

  /// No description provided for @sanskritHeading.
  ///
  /// In en, this message translates to:
  /// **'Sanskrit'**
  String get sanskritHeading;

  /// No description provided for @romanHeading.
  ///
  /// In en, this message translates to:
  /// **'Roman letters'**
  String get romanHeading;

  /// No description provided for @wordMeanings.
  ///
  /// In en, this message translates to:
  /// **'Word meanings'**
  String get wordMeanings;

  /// No description provided for @meaningHeading.
  ///
  /// In en, this message translates to:
  /// **'Meaning'**
  String get meaningHeading;

  /// No description provided for @pictureLabel.
  ///
  /// In en, this message translates to:
  /// **'Picture card for verse {id}'**
  String pictureLabel(String id);

  /// No description provided for @promiseLine.
  ///
  /// In en, this message translates to:
  /// **'Free forever. No ads, no account, no tracking. Works offline.'**
  String get promiseLine;

  /// No description provided for @translationCredit.
  ///
  /// In en, this message translates to:
  /// **'Translation: {name}'**
  String translationCredit(String name);

  /// No description provided for @switchToSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple view'**
  String get switchToSimple;

  /// No description provided for @switchToFull.
  ///
  /// In en, this message translates to:
  /// **'Full view'**
  String get switchToFull;

  /// No description provided for @verseRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String verseRange(String start, String end);

  /// No description provided for @groupNote.
  ///
  /// In en, this message translates to:
  /// **'Read together: {range}'**
  String groupNote(String range);

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Light or dark'**
  String get themeLabel;

  /// No description provided for @themePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get themePhone;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @pathLabel.
  ///
  /// In en, this message translates to:
  /// **'Reading path'**
  String get pathLabel;

  /// No description provided for @pathFull.
  ///
  /// In en, this message translates to:
  /// **'Full reading'**
  String get pathFull;

  /// No description provided for @pathWisdom.
  ///
  /// In en, this message translates to:
  /// **'Wisdom path'**
  String get pathWisdom;

  /// No description provided for @pathFullHint.
  ///
  /// In en, this message translates to:
  /// **'Every verse, in order, with the story around it.'**
  String get pathFullHint;

  /// No description provided for @pathWisdomHint.
  ///
  /// In en, this message translates to:
  /// **'Only the verses that teach, in order. A shorter read.'**
  String get pathWisdomHint;

  /// No description provided for @chapterVersesOf.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} verses'**
  String chapterVersesOf(String shown, String total);

  /// No description provided for @showFullVerse.
  ///
  /// In en, this message translates to:
  /// **'Show full verse'**
  String get showFullVerse;

  /// No description provided for @showLessVerse.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLessVerse;

  /// No description provided for @alwaysFullSanskrit.
  ///
  /// In en, this message translates to:
  /// **'Always show the full Sanskrit'**
  String get alwaysFullSanskrit;

  /// No description provided for @alwaysFullSanskritHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise the meaning comes first and the Sanskrit shows one line.'**
  String get alwaysFullSanskritHint;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'A new version of Shashwat is ready.'**
  String get updateAvailable;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the update. Keep reading.'**
  String get updateDownloading;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Update downloaded. Restart to use it.'**
  String get updateReady;

  /// No description provided for @updateRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get updateRestart;

  /// No description provided for @textSizeLevel.
  ///
  /// In en, this message translates to:
  /// **'Text size {level}. Tap to change.'**
  String textSizeLevel(String level);

  /// No description provided for @continueWhere.
  ///
  /// In en, this message translates to:
  /// **'Continue where you left off'**
  String get continueWhere;

  /// No description provided for @favourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get favourites;

  /// No description provided for @addFavourite.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get addFavourite;

  /// No description provided for @removeFavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get removeFavourite;

  /// No description provided for @favouritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tap the star on any verse to keep it here.'**
  String get favouritesEmpty;

  /// No description provided for @browseVerses.
  ///
  /// In en, this message translates to:
  /// **'All chapters and verses'**
  String get browseVerses;

  /// No description provided for @swipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe left or right for the next or previous verse.'**
  String get swipeHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
