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

  /// No description provided for @playerAppLine.
  ///
  /// In en, this message translates to:
  /// **'Shashwat · Bhagavad Gita'**
  String get playerAppLine;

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
  /// **'Translation modes, the chapter wheel and more, shown a little at a time.'**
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
  /// **'Daily verse'**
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

  /// No description provided for @translationMode.
  ///
  /// In en, this message translates to:
  /// **'Translation mode'**
  String get translationMode;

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
  /// **'{left, plural, =0{days. This week is kept.} =1{days. One more keeps the week.} other{days. {count} more keep the week.}}'**
  String rhythmNeed(int left, String count);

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
  /// **'Audio is coming soon. It will download one chapter at a time.'**
  String get audioSoon;

  /// No description provided for @noTranslationYet.
  ///
  /// In en, this message translates to:
  /// **'The translation of this verse is being prepared.'**
  String get noTranslationYet;

  /// No description provided for @fallbackEnglish.
  ///
  /// In en, this message translates to:
  /// **'Translation into your language is in progress, so this is shown in English for now.'**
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
  /// **'Arjuna said:'**
  String get speakerArjuna;

  /// No description provided for @speakerKrishna.
  ///
  /// In en, this message translates to:
  /// **'Krishna said:'**
  String get speakerKrishna;

  /// No description provided for @speakerSanjaya.
  ///
  /// In en, this message translates to:
  /// **'Sanjaya said:'**
  String get speakerSanjaya;

  /// No description provided for @speakerDhritarashtra.
  ///
  /// In en, this message translates to:
  /// **'Dhritarashtra said:'**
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

  /// No description provided for @greetNetaji.
  ///
  /// In en, this message translates to:
  /// **'Netaji Jayanti'**
  String get greetNetaji;

  /// No description provided for @greetRepublicDay.
  ///
  /// In en, this message translates to:
  /// **'Happy Republic Day'**
  String get greetRepublicDay;

  /// No description provided for @greetSaraswatiPuja.
  ///
  /// In en, this message translates to:
  /// **'Happy Saraswati Puja'**
  String get greetSaraswatiPuja;

  /// No description provided for @greetShivaratri.
  ///
  /// In en, this message translates to:
  /// **'Happy Maha Shivaratri'**
  String get greetShivaratri;

  /// No description provided for @greetHoli.
  ///
  /// In en, this message translates to:
  /// **'Happy Holi'**
  String get greetHoli;

  /// No description provided for @greetRamNavami.
  ///
  /// In en, this message translates to:
  /// **'Happy Ram Navami'**
  String get greetRamNavami;

  /// No description provided for @greetJanmashtami.
  ///
  /// In en, this message translates to:
  /// **'Happy Janmashtami'**
  String get greetJanmashtami;

  /// No description provided for @greetDurgaPuja.
  ///
  /// In en, this message translates to:
  /// **'Happy Durga Puja'**
  String get greetDurgaPuja;

  /// No description provided for @greetVijayaDashami.
  ///
  /// In en, this message translates to:
  /// **'Happy Vijaya Dashami'**
  String get greetVijayaDashami;

  /// No description provided for @greetDiwali.
  ///
  /// In en, this message translates to:
  /// **'Happy Diwali'**
  String get greetDiwali;

  /// No description provided for @greetGitaJayanti.
  ///
  /// In en, this message translates to:
  /// **'Happy Gita Jayanti'**
  String get greetGitaJayanti;

  /// No description provided for @verseLabel.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get verseLabel;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsMode.
  ///
  /// In en, this message translates to:
  /// **'View'**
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
  /// **'Free forever. No ads, no account, no tracking. Reading works offline.'**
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

  /// Second line of a linked group's number in verse lists, under the first verse, e.g. "to 1.30".
  ///
  /// In en, this message translates to:
  /// **'to {end}'**
  String verseRangeEnd(String end);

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
  /// **'Every verse'**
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
  /// **'The core of the Gita, without the scene-setting. A shorter read.'**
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

  /// No description provided for @continueAt.
  ///
  /// In en, this message translates to:
  /// **'Continue at {id}'**
  String continueAt(String id);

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

  /// One-time hint on the verse screen that verses can be swiped (D30).
  ///
  /// In en, this message translates to:
  /// **'Swipe to see the next verse'**
  String get swipeHint;

  /// No description provided for @feelingsIntro.
  ///
  /// In en, this message translates to:
  /// **'Having a hard day? Pick what fits. Each opens three verses.'**
  String get feelingsIntro;

  /// No description provided for @feelAnxious.
  ///
  /// In en, this message translates to:
  /// **'Anxious or worried'**
  String get feelAnxious;

  /// No description provided for @feelGrieving.
  ///
  /// In en, this message translates to:
  /// **'Grieving a loss'**
  String get feelGrieving;

  /// No description provided for @feelAngry.
  ///
  /// In en, this message translates to:
  /// **'Angry'**
  String get feelAngry;

  /// No description provided for @feelOverwhelmed.
  ///
  /// In en, this message translates to:
  /// **'Overwhelmed'**
  String get feelOverwhelmed;

  /// No description provided for @feelLost.
  ///
  /// In en, this message translates to:
  /// **'Lost or unsure'**
  String get feelLost;

  /// No description provided for @feelTired.
  ///
  /// In en, this message translates to:
  /// **'Tired and low'**
  String get feelTired;

  /// No description provided for @helplineTitle.
  ///
  /// In en, this message translates to:
  /// **'Need to talk to someone now?'**
  String get helplineTitle;

  /// No description provided for @helplineBody.
  ///
  /// In en, this message translates to:
  /// **'Tele-MANAS, India\'s free mental health helpline, is open 24 hours: 14416 or 1800-891-4416.'**
  String get helplineBody;

  /// No description provided for @hardDay.
  ///
  /// In en, this message translates to:
  /// **'Hard day? Find a verse'**
  String get hardDay;

  /// No description provided for @aboutTexts.
  ///
  /// In en, this message translates to:
  /// **'About the texts'**
  String get aboutTexts;

  /// No description provided for @aboutSanskritTitle.
  ///
  /// In en, this message translates to:
  /// **'Sanskrit'**
  String get aboutSanskritTitle;

  /// No description provided for @aboutSanskritBody.
  ///
  /// In en, this message translates to:
  /// **'The Sanskrit text is from the Gita Supersite, IIT Kanpur, checked against a second edition. It is ancient and free for everyone. The Bengali script and roman letters are made from it by this app.'**
  String get aboutSanskritBody;

  /// No description provided for @aboutOursTitle.
  ///
  /// In en, this message translates to:
  /// **'Faithful and Plain'**
  String get aboutOursTitle;

  /// No description provided for @aboutOursBody.
  ///
  /// In en, this message translates to:
  /// **'Our own translation, written from the Sanskrit for this app and free for anyone to reuse. It is a draft, now being reviewed by a Sanskrit scholar. Found a mistake? Write to shashwatgitaapp@gmail.com.'**
  String get aboutOursBody;

  /// No description provided for @aboutClassicTitle.
  ///
  /// In en, this message translates to:
  /// **'1922 translation'**
  String get aboutClassicTitle;

  /// No description provided for @aboutClassicBody.
  ///
  /// In en, this message translates to:
  /// **'Annie Besant\'s English translation, Madras, 1922. It is in the public domain.'**
  String get aboutClassicBody;

  /// No description provided for @aboutPicturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get aboutPicturesTitle;

  /// No description provided for @aboutPicturesBody.
  ///
  /// In en, this message translates to:
  /// **'Picture cards for the best-known verses, and a picture of each chapter\'s speaker for the rest. Made with open image models (Apache 2.0) and checked by hand. Krishna is shown only through symbols, such as the flute.'**
  String get aboutPicturesBody;

  /// No description provided for @readToday.
  ///
  /// In en, this message translates to:
  /// **'Read today'**
  String get readToday;

  /// No description provided for @tomorrowVerse.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow: {id}'**
  String tomorrowVerse(String id);

  /// No description provided for @versesReadOf.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} verses read'**
  String versesReadOf(String done, String total);

  /// No description provided for @weekDayKept.
  ///
  /// In en, this message translates to:
  /// **'{day}: read'**
  String weekDayKept(String day);

  /// No description provided for @weekDayOpen.
  ///
  /// In en, this message translates to:
  /// **'{day}: not yet'**
  String weekDayOpen(String day);

  /// No description provided for @welcomeNotSure.
  ///
  /// In en, this message translates to:
  /// **'Not sure? Start with Simple.'**
  String get welcomeNotSure;

  /// No description provided for @modeClassic.
  ///
  /// In en, this message translates to:
  /// **'1922'**
  String get modeClassic;

  /// No description provided for @showRoman.
  ///
  /// In en, this message translates to:
  /// **'Show the verse in roman letters too'**
  String get showRoman;

  /// No description provided for @showRomanHint.
  ///
  /// In en, this message translates to:
  /// **'A line under the Sanskrit, to help with pronunciation.'**
  String get showRomanHint;

  /// No description provided for @chaptersButton.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get chaptersButton;

  /// No description provided for @feelExam.
  ///
  /// In en, this message translates to:
  /// **'Before an exam'**
  String get feelExam;

  /// No description provided for @feelHurt.
  ///
  /// In en, this message translates to:
  /// **'Hurt by someone close'**
  String get feelHurt;

  /// First-use hint bubble under the language button (D41). Language names stay in their own script.
  ///
  /// In en, this message translates to:
  /// **'Tap here to change the language: English, বাংলা, हिन्दी'**
  String get hintLanguage;

  /// First-use hint bubble under the A+ text size button; mentions pinch (D41).
  ///
  /// In en, this message translates to:
  /// **'Tap here for bigger text, or spread two fingers on the verse'**
  String get hintTextSize;

  /// Settings row that replays the first-use hints (D41).
  ///
  /// In en, this message translates to:
  /// **'Show tips'**
  String get showTipsAgain;

  /// Subtitle of the Show tips again row.
  ///
  /// In en, this message translates to:
  /// **'Small hints for swiping, language and text size. Turns off by itself once you have seen them all.'**
  String get showTipsAgainHint;

  /// Snack bar after Show tips again.
  ///
  /// In en, this message translates to:
  /// **'Tips will show again.'**
  String get tipsWillShow;

  /// No description provided for @listenLoading.
  ///
  /// In en, this message translates to:
  /// **'Getting audio'**
  String get listenLoading;

  /// No description provided for @listenLoadingPercent.
  ///
  /// In en, this message translates to:
  /// **'Getting audio {percent}%'**
  String listenLoadingPercent(String percent);

  /// No description provided for @listenPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get listenPause;

  /// Listen button while paused from the notification or by a phone call; a tap carries on.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get listenResume;

  /// No description provided for @lowVolume.
  ///
  /// In en, this message translates to:
  /// **'Your volume is low. Turn it up to listen.'**
  String get lowVolume;

  /// No description provided for @audioOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect once to get this chapter\'s audio. Reading still works.'**
  String get audioOffline;

  /// No description provided for @audioFailed.
  ///
  /// In en, this message translates to:
  /// **'Audio could not load just now. Please try again later.'**
  String get audioFailed;

  /// No description provided for @audioPartial.
  ///
  /// In en, this message translates to:
  /// **'Part of this verse\'s audio isn\'t ready yet. The rest will play.'**
  String get audioPartial;

  /// No description provided for @sanskritAudio.
  ///
  /// In en, this message translates to:
  /// **'Sanskrit reading'**
  String get sanskritAudio;

  /// No description provided for @sanskritSpoken.
  ///
  /// In en, this message translates to:
  /// **'Spoken'**
  String get sanskritSpoken;

  /// No description provided for @sanskritChant.
  ///
  /// In en, this message translates to:
  /// **'Chanted'**
  String get sanskritChant;

  /// No description provided for @sanskritOff.
  ///
  /// In en, this message translates to:
  /// **'Off, meaning only'**
  String get sanskritOff;

  /// No description provided for @bedOn.
  ///
  /// In en, this message translates to:
  /// **'Soft background sound'**
  String get bedOn;

  /// No description provided for @bedOnHint.
  ///
  /// In en, this message translates to:
  /// **'Plays quietly under the voice.'**
  String get bedOnHint;

  /// No description provided for @bedVolume.
  ///
  /// In en, this message translates to:
  /// **'Background volume'**
  String get bedVolume;

  /// No description provided for @downloadAll.
  ///
  /// In en, this message translates to:
  /// **'Download all audio'**
  String get downloadAll;

  /// No description provided for @downloadAllHint.
  ///
  /// In en, this message translates to:
  /// **'For listening offline.'**
  String get downloadAllHint;

  /// No description provided for @downloadNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to download all audio.'**
  String get downloadNeedsInternet;

  /// No description provided for @deleteAudio.
  ///
  /// In en, this message translates to:
  /// **'Delete downloaded audio'**
  String get deleteAudio;

  /// No description provided for @audioDeleted.
  ///
  /// In en, this message translates to:
  /// **'Downloaded audio deleted.'**
  String get audioDeleted;

  /// No description provided for @downloadingAudio.
  ///
  /// In en, this message translates to:
  /// **'Downloading audio: {percent}%'**
  String downloadingAudio(String percent);

  /// No description provided for @audioSpaceUsed.
  ///
  /// In en, this message translates to:
  /// **'Using {size} on this phone'**
  String audioSpaceUsed(String size);

  /// No description provided for @aboutAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get aboutAudioTitle;

  /// No description provided for @aboutAudioBody.
  ///
  /// In en, this message translates to:
  /// **'The voices are made by computer from our own text, then checked by ear. Spoken Sanskrit, English and Hindi: Indic Parler-TTS by AI4Bharat (Apache 2.0). Sanskrit chant: Vagdhenu by Prof. Prathosh A P, IISc, in his own voice (Apache 2.0). Bengali: the app maker\'s own voice, through IndicF5 by AI4Bharat (MIT).'**
  String get aboutAudioBody;

  /// Bottom of Settings (D48): version name and Play version code.
  ///
  /// In en, this message translates to:
  /// **'Version {name} (code {code})'**
  String appVersion(String name, String code);

  /// No description provided for @reminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get reminderLabel;

  /// No description provided for @reminderSwitch.
  ///
  /// In en, this message translates to:
  /// **'Remind me once a day'**
  String get reminderSwitch;

  /// No description provided for @reminderHint.
  ///
  /// In en, this message translates to:
  /// **'Today\'s verse arrives as a notification.'**
  String get reminderHint;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get reminderTime;

  /// No description provided for @reminderRule.
  ///
  /// In en, this message translates to:
  /// **'If you skip 3 days, it comes every other day. After 7 days, it stops.'**
  String get reminderRule;

  /// No description provided for @reminderAction.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get reminderAction;

  /// No description provided for @reminderBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Shashwat. Turn them on in your phone\'s settings.'**
  String get reminderBlocked;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not share. Please try again.'**
  String get shareFailed;

  /// No description provided for @shareVerse.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareVerse;

  /// Second line of the message sent with a shared picture, above the Play Store link (D110).
  ///
  /// In en, this message translates to:
  /// **'Read it in the Shashwat app:'**
  String get shareAppLine;

  /// Top line of the share picture and its caption (D60).
  ///
  /// In en, this message translates to:
  /// **'Bhagavad Gita {id}'**
  String shareTitle(String id);

  /// No description provided for @downloadAllSizeMeaning.
  ///
  /// In en, this message translates to:
  /// **'{language}, about {size}'**
  String downloadAllSizeMeaning(String language, String size);

  /// No description provided for @downloadAllSize.
  ///
  /// In en, this message translates to:
  /// **'{language} + Sanskrit, about {size}'**
  String downloadAllSize(String language, String size);

  /// No description provided for @downloadOnMobile.
  ///
  /// In en, this message translates to:
  /// **'Downloading on mobile data. You can change this under Advanced.'**
  String get downloadOnMobile;

  /// No description provided for @downloadAnyNetwork.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi or mobile data.'**
  String get downloadAnyNetwork;

  /// No description provided for @downloadedOf.
  ///
  /// In en, this message translates to:
  /// **'{done} of about {total}'**
  String downloadedOf(String done, String total);

  /// No description provided for @downloadPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get downloadPause;

  /// No description provided for @downloadResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get downloadResume;

  /// No description provided for @downloadStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get downloadStop;

  /// No description provided for @downloadWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the internet: {percent}%'**
  String downloadWaiting(String percent);

  /// No description provided for @downloadWaitingWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi: {percent}%'**
  String downloadWaitingWifi(String percent);

  /// No description provided for @downloadPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused: {percent}%'**
  String downloadPaused(String percent);

  /// No description provided for @downloadComplete.
  ///
  /// In en, this message translates to:
  /// **'All audio is on this phone now.'**
  String get downloadComplete;

  /// No description provided for @downloadSomeMissing.
  ///
  /// In en, this message translates to:
  /// **'{count} files could not be downloaded. Tap Download all audio to try again.'**
  String downloadSomeMissing(String count);

  /// No description provided for @advancedTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advancedTitle;

  /// No description provided for @advancedHint.
  ///
  /// In en, this message translates to:
  /// **'Mobile data, Sanskrit lines, tips, delete audio'**
  String get advancedHint;

  /// No description provided for @downloadOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Download chapter audio on'**
  String get downloadOnLabel;

  /// No description provided for @networkWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi only'**
  String get networkWifiOnly;

  /// No description provided for @networkMobile.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi + mobile data'**
  String get networkMobile;

  /// No description provided for @networkHint.
  ///
  /// In en, this message translates to:
  /// **'On mobile data, Listen always gets the verse you tap and the next 3. Whole chapters wait for Wi-Fi unless you pick mobile data.'**
  String get networkHint;

  /// No description provided for @todayEachDay.
  ///
  /// In en, this message translates to:
  /// **'Open on today\'s verse each day'**
  String get todayEachDay;

  /// No description provided for @todayEachDayHint.
  ///
  /// In en, this message translates to:
  /// **'Simple view: a new day starts on today\'s verse, with a link back to where you were.'**
  String get todayEachDayHint;

  /// No description provided for @mobileDataNote.
  ///
  /// In en, this message translates to:
  /// **'On mobile data, Listen gets the next 3 verses. Whole chapters wait for Wi-Fi.'**
  String get mobileDataNote;

  /// No description provided for @helplineIndia.
  ///
  /// In en, this message translates to:
  /// **'Tele-MANAS, India\'s free mental health helpline, open 24 hours.'**
  String get helplineIndia;

  /// No description provided for @callNumber.
  ///
  /// In en, this message translates to:
  /// **'Call {number}'**
  String callNumber(String number);

  /// No description provided for @helplineWorld.
  ///
  /// In en, this message translates to:
  /// **'Free, confidential helplines in over 100 countries.'**
  String get helplineWorld;

  /// No description provided for @findHelpline.
  ///
  /// In en, this message translates to:
  /// **'Find a helpline near you'**
  String get findHelpline;

  /// No description provided for @opensHelplineSite.
  ///
  /// In en, this message translates to:
  /// **'Opens findahelpline.com'**
  String get opensHelplineSite;

  /// Verse search on the Chapters page (D85).
  ///
  /// In en, this message translates to:
  /// **'Word or verse, like 2.47'**
  String get searchHint;

  /// Verse search on the Chapters page (D85).
  ///
  /// In en, this message translates to:
  /// **'1 verse'**
  String get searchOneVerse;

  /// Verse search on the Chapters page (D85).
  ///
  /// In en, this message translates to:
  /// **'No verse found. Try another word, or a verse number like 2.47'**
  String get searchNone;

  /// Verse search on the Chapters page (D85).
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// Privacy policy in Settings. The English text must match store/privacy-policy.md word for word (test/privacy_policy_test.dart).
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyTitle;

  /// No description provided for @privacyIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Shashwat: Bhagavad Gita Daily'**
  String get privacyIntroTitle;

  /// No description provided for @privacyIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Last updated: 22 December 2026\n\nShashwat is a free Bhagavad Gita app for Android, published on Google Play by Shashwat App. It has no account, no ads, no analytics and no tracking. This page explains what that means.'**
  String get privacyIntroBody;

  /// No description provided for @privacyCollectTitle.
  ///
  /// In en, this message translates to:
  /// **'What we collect'**
  String get privacyCollectTitle;

  /// No description provided for @privacyCollectBody.
  ///
  /// In en, this message translates to:
  /// **'We collect no personal data. We do not sell or share any, and there is nothing to sign up for.'**
  String get privacyCollectBody;

  /// No description provided for @privacyPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'What stays on your phone'**
  String get privacyPhoneTitle;

  /// No description provided for @privacyPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'Your settings, reading progress, favourites, reminder time and downloaded audio are saved only on your phone. Words you type in search stay on your phone too. We cannot see any of it. Uninstalling the app or clearing its storage deletes it all.'**
  String get privacyPhoneBody;

  /// No description provided for @privacyListenTitle.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get privacyListenTitle;

  /// No description provided for @privacyListenBody.
  ///
  /// In en, this message translates to:
  /// **'Reading works offline. When you use Listen or Download all audio, the app downloads audio files from our own server, which runs on Cloudflare. The request names the file, not you. Like any website, Cloudflare receives your IP address in order to send the file. We keep no logs of these requests and never use them to identify you.'**
  String get privacyListenBody;

  /// No description provided for @privacyUpdatesTitle.
  ///
  /// In en, this message translates to:
  /// **'App updates'**
  String get privacyUpdatesTitle;

  /// No description provided for @privacyUpdatesBody.
  ///
  /// In en, this message translates to:
  /// **'The app asks Google Play on your phone whether a newer version is ready. Google handles this under its own privacy policy.'**
  String get privacyUpdatesBody;

  /// No description provided for @privacyLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Helplines and sharing'**
  String get privacyLinksTitle;

  /// No description provided for @privacyLinksBody.
  ///
  /// In en, this message translates to:
  /// **'The helpline buttons in Feelings open your phone\'s dialer or the website findahelpline.com, which has its own privacy policy. Sharing a verse sends a picture only when you choose to, and only to the app you pick. We are not told about either.'**
  String get privacyLinksBody;

  /// No description provided for @privacyReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get privacyReminderTitle;

  /// No description provided for @privacyReminderBody.
  ///
  /// In en, this message translates to:
  /// **'If you turn on the daily reminder, your phone schedules it by itself. Nothing is sent anywhere.'**
  String get privacyReminderBody;

  /// No description provided for @privacyChildrenTitle.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get privacyChildrenTitle;

  /// No description provided for @privacyChildrenBody.
  ///
  /// In en, this message translates to:
  /// **'The app collects no personal data from anyone, including children.'**
  String get privacyChildrenBody;

  /// No description provided for @privacyChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes to this policy'**
  String get privacyChangesTitle;

  /// No description provided for @privacyChangesBody.
  ///
  /// In en, this message translates to:
  /// **'If this policy changes, we will update this page and the date at the top.'**
  String get privacyChangesBody;

  /// No description provided for @privacyContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get privacyContactTitle;

  /// No description provided for @privacyContactBody.
  ///
  /// In en, this message translates to:
  /// **'Questions about privacy: shashwatgitaapp@gmail.com. If you write to us, we use your email address only to reply. Ask us at any time and we will delete your message.'**
  String get privacyContactBody;

  /// No description provided for @addressCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied'**
  String get addressCopied;

  /// No description provided for @listenContinuously.
  ///
  /// In en, this message translates to:
  /// **'Listen continuously'**
  String get listenContinuously;

  /// No description provided for @listenContinuouslyHint.
  ///
  /// In en, this message translates to:
  /// **'Plays on, verse after verse: to the end of the chapter, or for 5 minutes from the daily verse. Off: one verse each time.'**
  String get listenContinuouslyHint;

  /// No description provided for @minutesLeft.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesLeft(String minutes);

  /// No description provided for @sleepTimerTitle.
  ///
  /// In en, this message translates to:
  /// **'When should Listen stop?'**
  String get sleepTimerTitle;

  /// No description provided for @stopAtChapterEnd.
  ///
  /// In en, this message translates to:
  /// **'At the end of the chapter'**
  String get stopAtChapterEnd;

  /// No description provided for @stopInMinutes.
  ///
  /// In en, this message translates to:
  /// **'In {minutes} minutes'**
  String stopInMinutes(String minutes);

  /// No description provided for @stopInHour.
  ///
  /// In en, this message translates to:
  /// **'In 1 hour'**
  String get stopInHour;

  /// No description provided for @stopSheetNote.
  ///
  /// In en, this message translates to:
  /// **'The verse playing always finishes, then the tanpura fades out.'**
  String get stopSheetNote;

  /// No description provided for @listenChapter.
  ///
  /// In en, this message translates to:
  /// **'Listen to this chapter'**
  String get listenChapter;

  /// No description provided for @listenChapterAbout.
  ///
  /// In en, this message translates to:
  /// **'About {minutes} min · {size}'**
  String listenChapterAbout(String minutes, String size);

  /// No description provided for @hintListenOn.
  ///
  /// In en, this message translates to:
  /// **'Listen plays on, verse after verse. You can turn this off in Settings.'**
  String get hintListenOn;

  /// Second line of the phone's player while Listen plays on (D93).
  ///
  /// In en, this message translates to:
  /// **'{minutes} min left · Shashwat'**
  String playerMinutesLeft(String minutes);

  /// No description provided for @daysTitle.
  ///
  /// In en, this message translates to:
  /// **'The Gita in 18 days'**
  String get daysTitle;

  /// No description provided for @daysCardText.
  ///
  /// In en, this message translates to:
  /// **'One chapter a day, its key verses only. A few minutes.'**
  String get daysCardText;

  /// No description provided for @daysStart.
  ///
  /// In en, this message translates to:
  /// **'Start day 1'**
  String get daysStart;

  /// No description provided for @daysDayOf.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of 18'**
  String daysDayOf(String day);

  /// No description provided for @daysDay.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String daysDay(String day);

  /// No description provided for @daysListen.
  ///
  /// In en, this message translates to:
  /// **'Listen to day {day}'**
  String daysListen(String day);

  /// No description provided for @daysAll.
  ///
  /// In en, this message translates to:
  /// **'See all 18 days'**
  String get daysAll;

  /// No description provided for @daysOneDone.
  ///
  /// In en, this message translates to:
  /// **'1 day done'**
  String get daysOneDone;

  /// No description provided for @daysDone.
  ///
  /// In en, this message translates to:
  /// **'{count} days done'**
  String daysDone(String count);

  /// No description provided for @daysReady.
  ///
  /// In en, this message translates to:
  /// **'Day {day} is ready whenever you are.'**
  String daysReady(String day);

  /// No description provided for @daysDayDone.
  ///
  /// In en, this message translates to:
  /// **'Day {day} done'**
  String daysDayDone(String day);

  /// No description provided for @daysGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go to day {day}'**
  String daysGoTo(String day);

  /// No description provided for @daysAllDone.
  ///
  /// In en, this message translates to:
  /// **'All 18 days done'**
  String get daysAllDone;

  /// No description provided for @daysStop.
  ///
  /// In en, this message translates to:
  /// **'Stop for now'**
  String get daysStop;

  /// No description provided for @daysStopped.
  ///
  /// In en, this message translates to:
  /// **'Your days are kept. Come back any time from Chapters.'**
  String get daysStopped;

  /// No description provided for @daysAgain.
  ///
  /// In en, this message translates to:
  /// **'Start again from day 1'**
  String get daysAgain;

  /// No description provided for @daysFinishTitle.
  ///
  /// In en, this message translates to:
  /// **'You have walked through the whole Gita'**
  String get daysFinishTitle;

  /// No description provided for @daysFinishText.
  ///
  /// In en, this message translates to:
  /// **'18 chapters, in your own time.'**
  String get daysFinishText;

  /// No description provided for @daysShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get daysShare;

  /// No description provided for @daysShareText.
  ///
  /// In en, this message translates to:
  /// **'I have walked through the whole Gita, one chapter at a time.'**
  String get daysShareText;

  /// No description provided for @daysEveryVerse.
  ///
  /// In en, this message translates to:
  /// **'Read every verse next'**
  String get daysEveryVerse;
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
