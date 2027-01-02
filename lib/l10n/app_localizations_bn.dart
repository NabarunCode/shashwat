// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appName => 'শাশ্বত';

  @override
  String get playerAppLine => 'শাশ্বত · ভগবদ্গীতা';

  @override
  String get welcomeTitle => 'আপনি কীভাবে পড়তে চান?';

  @override
  String get welcomeSimpleTitle => 'সহজ';

  @override
  String get welcomeSimpleBody =>
      'বড় লেখা, একটাই ভাষা। শুধু শোনা, আগের আর পরের শ্লোক।';

  @override
  String get welcomeFullTitle => 'সব সুবিধা';

  @override
  String get welcomeFullBody =>
      'অনুবাদের ধরন, অধ্যায়-চক্র আর আরও অনেক কিছু, একটু একটু করে খুলবে।';

  @override
  String get welcomeChangeLater =>
      'পরে যেকোনো সময় সেটিংসে গিয়ে বদলাতে পারবেন।';

  @override
  String get languageLabel => 'ভাষা';

  @override
  String get navToday => 'আজকের শ্লোক';

  @override
  String get navRead => 'পড়ুন';

  @override
  String get navListen => 'শুনুন';

  @override
  String get navCards => 'কার্ড';

  @override
  String get navFeelings => 'মনের কথা';

  @override
  String get translationMode => 'অনুবাদের ধরন';

  @override
  String get modeSanskrit => 'সংস্কৃত';

  @override
  String get modeWord => 'শব্দ';

  @override
  String get modeFaithful => 'মূলের কাছে';

  @override
  String get modePlain => 'সোজা কথায়';

  @override
  String get modeEveryday => 'রোজকার';

  @override
  String get listenSoon => 'শুনুন · শিগগিরই আসছে';

  @override
  String get listen => 'শুনুন';

  @override
  String chaptersDone(String done, String total) {
    return '$total-র মধ্যে $done';
  }

  @override
  String get chaptersWord => 'অধ্যায়';

  @override
  String nowChapter(String name) {
    return 'এখন: $name';
  }

  @override
  String chapterWheelLabel(int done) {
    return 'অধ্যায়-চক্র: ১৮-র মধ্যে $doneটা অধ্যায় শেষ';
  }

  @override
  String get thisWeek => 'এই সপ্তাহ';

  @override
  String rhythmDays(String done) {
    return '৫-এর মধ্যে $done';
  }

  @override
  String rhythmNeed(int left, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'দিন। আর $count দিন হলেই সপ্তাহ পূর্ণ।',
      one: 'দিন। আর একদিন হলেই সপ্তাহ পূর্ণ।',
      zero: 'দিন। এই সপ্তাহ পূর্ণ হল।',
    );
    return '$_temp0';
  }

  @override
  String cardsCount(String count, String total) {
    return '$total-র মধ্যে $countটা ছবি-কার্ড';
  }

  @override
  String get cardsRecallSoon => 'মনে করার খেলা শিগগিরই আসছে';

  @override
  String get audioSoon =>
      'শোনার ব্যবস্থা শিগগিরই আসছে। এক-একটা অধ্যায় করে ডাউনলোড হবে।';

  @override
  String get noTranslationYet => 'এই শ্লোকের অনুবাদ তৈরি হচ্ছে।';

  @override
  String get fallbackEnglish =>
      'বাংলা অনুবাদের কাজ চলছে, তাই আপাতত ইংরেজিতে দেখানো হল।';

  @override
  String get fallbackMode =>
      'এই শ্লোকের জন্য এই ধরনটা এখনও তৈরি হয়নি, তাই অন্যটা দেখানো হল।';

  @override
  String get wordsNotReady => 'এই শ্লোকের শব্দের মানে তৈরি হচ্ছে।';

  @override
  String get speakerArjuna => 'অর্জুন বললেন:';

  @override
  String get speakerKrishna => 'শ্রীকৃষ্ণ বললেন:';

  @override
  String get speakerSanjaya => 'সঞ্জয় বললেন:';

  @override
  String get speakerDhritarashtra => 'ধৃতরাষ্ট্র বললেন:';

  @override
  String verseTitle(String id) {
    return 'শ্লোক $id';
  }

  @override
  String chapterTitle(String number) {
    return 'অধ্যায় $number';
  }

  @override
  String chapterVerses(String count) {
    return '$countটা শ্লোক';
  }

  @override
  String get chapterNotBundled =>
      'এই অধ্যায়ের শ্লোক এখনও এই টেস্ট সংস্করণে নেই।';

  @override
  String get previousVerse => 'আগের শ্লোক';

  @override
  String get nextVerse => 'পরের শ্লোক';

  @override
  String readFullPassage(String start, String end) {
    return 'পুরো পাঠটা পড়ুন ($start থেকে $end)';
  }

  @override
  String passageTitle(String start, String end) {
    return 'পাঠ $start থেকে $end';
  }

  @override
  String get textBigger => 'লেখা বড় করুন';

  @override
  String get todayLabel => 'আজকের শ্লোক';

  @override
  String get greetNetaji => 'নেতাজি জয়ন্তী';

  @override
  String get greetRepublicDay => 'শুভ প্রজাতন্ত্র দিবস';

  @override
  String get greetSaraswatiPuja => 'শুভ সরস্বতী পূজা';

  @override
  String get greetShivaratri => 'শুভ মহাশিবরাত্রি';

  @override
  String get greetHoli => 'শুভ দোলযাত্রা';

  @override
  String get greetRamNavami => 'শুভ রামনবমী';

  @override
  String get greetJanmashtami => 'শুভ জন্মাষ্টমী';

  @override
  String get greetDurgaPuja => 'শুভ মহাষ্টমী';

  @override
  String get greetVijayaDashami => 'শুভ বিজয়া';

  @override
  String get greetDiwali => 'শুভ দীপাবলি';

  @override
  String get greetGitaJayanti => 'শুভ গীতা জয়ন্তী';

  @override
  String get verseLabel => 'শ্লোক';

  @override
  String get settings => 'সেটিংস';

  @override
  String get settingsMode => 'দেখার ধরন';

  @override
  String get phoneLanguage => 'ফোনের ভাষা';

  @override
  String get revealAll => 'সব সুবিধা এখনই দেখান';

  @override
  String get revealAllHint =>
      'টেস্টারদের জন্য। সাধারণত সাপ্তাহিক অভ্যাস ৩ দিন পরে আর কার্ড এক সপ্তাহ পরে দেখা যায়।';

  @override
  String get sampleNotice =>
      'টেস্ট সংস্করণ: অল্প কয়েকটা নমুনা শ্লোক। অনুবাদ এখনও যাচাই হয়নি।';

  @override
  String get sourcesTitle => 'উৎস আর লাইসেন্স';

  @override
  String get sanskritHeading => 'সংস্কৃত';

  @override
  String get romanHeading => 'রোমান হরফে';

  @override
  String get wordMeanings => 'শব্দের মানে';

  @override
  String get meaningHeading => 'মানে';

  @override
  String pictureLabel(String id) {
    return 'শ্লোক $id-এর ছবি-কার্ড';
  }

  @override
  String get promiseLine =>
      'চিরকাল বিনামূল্যে। বিজ্ঞাপন নেই, অ্যাকাউন্ট নেই, কেউ আপনার ওপর নজর রাখে না। পড়া চলে ইন্টারনেট ছাড়াই।';

  @override
  String translationCredit(String name) {
    return 'অনুবাদ: $name';
  }

  @override
  String get switchToSimple => 'সহজ পাঠ';

  @override
  String get switchToFull => 'সব সুবিধা';

  @override
  String verseRange(String start, String end) {
    return '$start থেকে $end';
  }

  @override
  String verseRangeEnd(String end) {
    return 'থেকে $end';
  }

  @override
  String groupNote(String range) {
    return 'একসঙ্গে পড়ুন: $range';
  }

  @override
  String get themeLabel => 'হালকা না গাঢ়';

  @override
  String get themePhone => 'ফোনের মতো';

  @override
  String get themeDark => 'গাঢ়';

  @override
  String get themeLight => 'হালকা';

  @override
  String get pathLabel => 'পড়ার পথ';

  @override
  String get pathFull => 'সব শ্লোক';

  @override
  String get pathWisdom => 'মূল শিক্ষা';

  @override
  String get pathFullHint => 'প্রতিটা শ্লোক, পরপর, প্রসঙ্গসহ।';

  @override
  String get pathWisdomHint =>
      'গীতার মূল শিক্ষা, যুদ্ধের দৃশ্যের বর্ণনা বাদ দিয়ে। ছোট পাঠ।';

  @override
  String chapterVersesOf(String shown, String total) {
    return '$total-র মধ্যে $shownটা শ্লোক';
  }

  @override
  String get showFullVerse => 'পুরো শ্লোক দেখুন';

  @override
  String get showLessVerse => 'কম দেখান';

  @override
  String get alwaysFullSanskrit => 'সবসময় পুরো সংস্কৃত শ্লোক দেখান';

  @override
  String get alwaysFullSanskritHint =>
      'না হলে আগে মানে, আর সংস্কৃতের একটা লাইন দেখানো হবে।';

  @override
  String get updateAvailable => 'শাশ্বতের নতুন আপডেট এসেছে।';

  @override
  String get updateNow => 'আপডেট করুন';

  @override
  String get updateLater => 'পরে';

  @override
  String get updateDownloading => 'আপডেট ডাউনলোড হচ্ছে। পড়তে থাকুন।';

  @override
  String get updateReady =>
      'আপডেট ডাউনলোড হয়ে গেছে। চালু করতে অ্যাপটা আবার খুলুন।';

  @override
  String get updateRestart => 'আবার খুলুন';

  @override
  String textSizeLevel(String level) {
    return 'লেখার মাপ $level। বদলাতে ছুঁয়ে দিন।';
  }

  @override
  String continueAt(String id) {
    return '$id থেকে পড়ুন';
  }

  @override
  String get continueWhere => 'যেখানে থেমেছিলেন, সেখান থেকে পড়ুন';

  @override
  String get favourites => 'প্রিয় শ্লোক';

  @override
  String get addFavourite => 'প্রিয় শ্লোকে রাখুন';

  @override
  String get removeFavourite => 'প্রিয় শ্লোক থেকে সরান';

  @override
  String get favouritesEmpty => 'যে কোনও শ্লোকে তারাটা ছুঁলে সেটা এখানে থাকবে।';

  @override
  String get swipeHint => 'পরের শ্লোক দেখতে সোয়াইপ করুন';

  @override
  String get feelingsIntro =>
      'মনটা ভারী লাগছে? যেটা মেলে, বেছে নিন। প্রতিটায় তিনটে শ্লোক।';

  @override
  String get feelAnxious => 'দুশ্চিন্তা হচ্ছে';

  @override
  String get feelGrieving => 'কাউকে হারিয়েছি';

  @override
  String get feelAngry => 'রাগ হচ্ছে';

  @override
  String get feelOverwhelmed => 'সব যেন ঘাড়ে চেপে বসেছে';

  @override
  String get feelLost => 'দিশা পাচ্ছি না';

  @override
  String get feelTired => 'ক্লান্ত, মন খারাপ';

  @override
  String get helplineTitle => 'এখনই কারও সঙ্গে কথা বলা দরকার?';

  @override
  String get helplineBody =>
      'টেলি-মানস, ভারত সরকারের বিনামূল্যের মানসিক স্বাস্থ্য হেল্পলাইন, ২৪ ঘণ্টা খোলা: 14416 বা 1800-891-4416।';

  @override
  String get hardDay => 'মনটা ভারী? একটা শ্লোক খুঁজুন';

  @override
  String get aboutTexts => 'লেখাগুলো কোথা থেকে';

  @override
  String get aboutSanskritTitle => 'সংস্কৃত';

  @override
  String get aboutSanskritBody =>
      'সংস্কৃত পাঠ নেওয়া হয়েছে আইআইটি কানপুরের গীতা সুপারসাইট থেকে, আরেকটা সংস্করণের সঙ্গে মিলিয়ে দেখা। এটা প্রাচীন, সবার জন্য খোলা। বাংলা হরফ আর রোমান হরফ এই অ্যাপ এখান থেকেই বানিয়েছে।';

  @override
  String get aboutOursTitle => 'মূলের কাছে আর সোজা কথায়';

  @override
  String get aboutOursBody =>
      'আমাদের নিজেদের অনুবাদ, সংস্কৃত থেকে এই অ্যাপের জন্য লেখা, যে কেউ আবার ব্যবহার করতে পারেন। এটা খসড়া, এখন একজন সংস্কৃত পণ্ডিত দেখছেন। কোনো ভুল চোখে পড়লে লিখুন: shashwatgitaapp@gmail.com';

  @override
  String get aboutClassicTitle => '১৯২২-এর অনুবাদ';

  @override
  String get aboutClassicBody =>
      'অ্যানি বেসান্তের ইংরেজি অনুবাদ, মাদ্রাজ, ১৯২২। এটা পাবলিক ডোমেনে।';

  @override
  String get aboutPicturesTitle => 'ছবি';

  @override
  String get aboutPicturesBody =>
      'সবচেয়ে পরিচিত শ্লোকগুলোর ছবির কার্ড, আর বাকিগুলোয় সেই অধ্যায়ের বক্তার ছবি। খোলা ইমেজ মডেল (Apache 2.0) দিয়ে বানানো, প্রতিটা ছবি হাতে দেখে নেওয়া। কৃষ্ণকে শুধু প্রতীকে দেখানো হয়েছে, যেমন বাঁশি।';

  @override
  String get readToday => 'আজ পড়া হয়েছে';

  @override
  String tomorrowVerse(String id) {
    return 'কাল: $id';
  }

  @override
  String versesReadOf(String done, String total) {
    return '$total-এর মধ্যে $doneটা শ্লোক পড়া';
  }

  @override
  String weekDayKept(String day) {
    return '$day: পড়া হয়েছে';
  }

  @override
  String weekDayOpen(String day) {
    return '$day: এখনও নয়';
  }

  @override
  String get welcomeNotSure => 'ঠিক বুঝতে পারছেন না? সহজ পাঠ দিয়ে শুরু করুন।';

  @override
  String get modeClassic => '১৯২২';

  @override
  String get showRoman => 'শ্লোক রোমান হরফেও দেখান';

  @override
  String get showRomanHint => 'সংস্কৃতের নিচে একটা লাইন, উচ্চারণে সুবিধে হবে।';

  @override
  String get chaptersButton => 'অধ্যায়';

  @override
  String get feelExam => 'পরীক্ষার আগে';

  @override
  String get feelHurt => 'কাছের কেউ কষ্ট দিয়েছে';

  @override
  String get hintLanguage =>
      'ভাষা বদলাতে এখানে ছুঁয়ে দিন: বাংলা, English, हिन्दी';

  @override
  String get hintTextSize =>
      'লেখা বড় করতে এখানে ছুঁয়ে দিন, বা দুই আঙুলে টেনে বড় করুন';

  @override
  String get showTipsAgain => 'টিপস দেখান';

  @override
  String get showTipsAgainHint =>
      'সোয়াইপ, ভাষা আর লেখার মাপের ছোট ছোট টিপস। সব দেখা হয়ে গেলে নিজে থেকেই বন্ধ হয়ে যাবে।';

  @override
  String get tipsWillShow => 'টিপসগুলো আবার দেখা যাবে।';

  @override
  String get listenLoading => 'অডিও আসছে';

  @override
  String listenLoadingPercent(String percent) {
    return 'অডিও আসছে $percent%';
  }

  @override
  String get listenPause => 'থামান';

  @override
  String get listenResume => 'চালিয়ে শুনুন';

  @override
  String get lowVolume => 'আওয়াজ খুব কম। শুনতে হলে ভলিউম বাড়ান।';

  @override
  String get audioOffline =>
      'এই অধ্যায়ের অডিও পেতে একবার ইন্টারনেটে যুক্ত হন। পড়া এখনও চলবে।';

  @override
  String get audioFailed => 'এখন অডিও আনা গেল না। একটু পরে আবার চেষ্টা করুন।';

  @override
  String get audioPartial =>
      'এই শ্লোকের কিছু অডিও এখনও তৈরি হয়নি। বাকিটা শোনা যাবে।';

  @override
  String get sanskritAudio => 'সংস্কৃত শ্লোক';

  @override
  String get sanskritSpoken => 'সাধারণ পাঠ';

  @override
  String get sanskritChant => 'সুরে পাঠ';

  @override
  String get sanskritOff => 'বন্ধ, শুধু মানে';

  @override
  String get bedOn => 'হালকা পিছনের সুর';

  @override
  String get bedOnHint => 'গলার নিচে আস্তে বাজে।';

  @override
  String get bedVolume => 'পিছনের সুরের আওয়াজ';

  @override
  String get downloadAll => 'সব অডিও ডাউনলোড করুন';

  @override
  String get downloadAllHint => 'ইন্টারনেট ছাড়া শোনার জন্য।';

  @override
  String get downloadNeedsInternet =>
      'সব অডিও ডাউনলোড করতে ইন্টারনেটে যুক্ত হন।';

  @override
  String get deleteAudio => 'ডাউনলোড করা অডিও মুছুন';

  @override
  String get audioDeleted => 'ডাউনলোড করা অডিও মুছে ফেলা হল।';

  @override
  String downloadingAudio(String percent) {
    return 'অডিও ডাউনলোড হচ্ছে: $percent%';
  }

  @override
  String audioSpaceUsed(String size) {
    return 'এই ফোনে $size জায়গা নিয়েছে';
  }

  @override
  String get aboutAudioTitle => 'অডিও';

  @override
  String get aboutAudioBody =>
      'এই গলাগুলো আমাদের নিজেদের লেখা থেকে কম্পিউটারে তৈরি, তারপর কানে শুনে যাচাই করা। বলা সংস্কৃত, ইংরেজি আর হিন্দি: AI4Bharat-এর Indic Parler-TTS (Apache 2.0)। সুরে সংস্কৃত পাঠ: IISc-র অধ্যাপক প্রথোষ এ পি-র Vagdhenu, ওঁর নিজের গলায় (Apache 2.0)। বাংলা: অ্যাপ যিনি বানিয়েছেন তাঁর নিজের গলা, AI4Bharat-এর IndicF5 দিয়ে (MIT)।';

  @override
  String appVersion(String name, String code) {
    return 'সংস্করণ $name (কোড $code)';
  }

  @override
  String get reminderLabel => 'রোজের রিমাইন্ডার';

  @override
  String get reminderSwitch => 'দিনে একবার মনে করিয়ে দিন';

  @override
  String get reminderHint => 'আজকের শ্লোক নোটিফিকেশনে আসবে।';

  @override
  String get reminderTime => 'সময়';

  @override
  String get reminderRule =>
      '৩ দিন না খুললে একদিন অন্তর আসবে, ৭ দিন পরে থেমে যাবে।';

  @override
  String get reminderAction => 'পড়ুন';

  @override
  String get reminderBlocked =>
      'শাশ্বতের নোটিফিকেশন বন্ধ আছে। ফোনের সেটিংসে চালু করুন।';

  @override
  String get shareFailed => 'শেয়ার করা গেল না। আবার চেষ্টা করুন।';

  @override
  String get shareVerse => 'শেয়ার করুন';

  @override
  String get shareAppLine => 'শাশ্বত অ্যাপে পড়ুন:';

  @override
  String shareTitle(String id) {
    return 'গীতা $id';
  }

  @override
  String downloadAllSizeMeaning(String language, String size) {
    return '$language, প্রায় $size';
  }

  @override
  String downloadAllSize(String language, String size) {
    return '$language + সংস্কৃত, প্রায় $size';
  }

  @override
  String get downloadOnMobile =>
      'মোবাইল ডেটায় ডাউনলোড হচ্ছে। “আরও সেটিংস”-এ গিয়ে এটা বদলাতে পারেন।';

  @override
  String get downloadAnyNetwork => 'ওয়াই-ফাই বা মোবাইল ডেটায়।';

  @override
  String downloadedOf(String done, String total) {
    return 'প্রায় $total-এর মধ্যে $done';
  }

  @override
  String get downloadPause => 'থামান';

  @override
  String get downloadResume => 'আবার চালু করুন';

  @override
  String get downloadStop => 'বন্ধ করুন';

  @override
  String downloadWaiting(String percent) {
    return 'ইন্টারনেটের অপেক্ষায়: $percent%';
  }

  @override
  String downloadWaitingWifi(String percent) {
    return 'ওয়াই-ফাইয়ের অপেক্ষায়: $percent%';
  }

  @override
  String downloadPaused(String percent) {
    return 'থামানো আছে: $percent%';
  }

  @override
  String get downloadComplete => 'সব অডিও এখন এই ফোনে আছে।';

  @override
  String downloadSomeMissing(String count) {
    return '$countটা ফাইল ডাউনলোড হয়নি। আবার চেষ্টা করতে \"সব অডিও ডাউনলোড করুন\" টিপুন।';
  }

  @override
  String get advancedTitle => 'আরও সেটিংস';

  @override
  String get advancedHint => 'মোবাইল ডেটা, সংস্কৃত লাইন, টিপস, অডিও মোছা';

  @override
  String get downloadOnLabel => 'অধ্যায়ের অডিও কীসে ডাউনলোড হবে';

  @override
  String get networkWifiOnly => 'শুধু ওয়াই-ফাই';

  @override
  String get networkMobile => 'ওয়াই-ফাই + মোবাইল ডেটা';

  @override
  String get networkHint =>
      'মোবাইল ডেটায় শুধু আপনার বাছা শ্লোক আর পরের ৩টে শ্লোক আসে। পুরো অধ্যায় আসে ওয়াই-ফাইতে, যদি না আপনি মোবাইল ডেটা বেছে নেন।';

  @override
  String get todayEachDay => 'রোজ আজকের শ্লোক দিয়ে শুরু করুন';

  @override
  String get todayEachDayHint =>
      'সহজ ভিউ: নতুন দিন শুরু হয় আজকের শ্লোক দিয়ে, সঙ্গে আগের জায়গায় ফেরার লিংক থাকে।';

  @override
  String get mobileDataNote =>
      'মোবাইল ডেটায় শুধু পরের ৩টে শ্লোক আসে। পুরো অধ্যায় আসবে ওয়াই-ফাইতে।';

  @override
  String get helplineIndia =>
      'টেলি-মানস, ভারত সরকারের বিনামূল্যের মানসিক স্বাস্থ্য হেল্পলাইন, ২৪ ঘণ্টা খোলা।';

  @override
  String callNumber(String number) {
    return '$number-এ ফোন করুন';
  }

  @override
  String get helplineWorld =>
      '১০০টার বেশি দেশে বিনামূল্যের, গোপনীয় হেল্পলাইন।';

  @override
  String get findHelpline => 'কাছাকাছি হেল্পলাইন খুঁজুন';

  @override
  String get opensHelplineSite => 'findahelpline.com খুলবে';

  @override
  String get searchHint => 'শব্দ বা শ্লোক, যেমন ২.৪৭';

  @override
  String get searchOneVerse => '১টা শ্লোক';

  @override
  String get searchNone =>
      'কোনো শ্লোক পাওয়া গেল না। অন্য শব্দ বা শ্লোকের নম্বর লিখে দেখুন, যেমন ২.৪৭';

  @override
  String get clearSearch => 'খোঁজা মুছুন';

  @override
  String get privacyTitle => 'গোপনীয়তা নীতি';

  @override
  String get privacyIntroTitle => 'Shashwat: Bhagavad Gita Daily';

  @override
  String get privacyIntroBody =>
      'শেষ বদল: ২২ ডিসেম্বর ২০২৬\n\nশাশ্বত Android-এর জন্য ভগবদ্গীতার একটা বিনামূল্যের অ্যাপ, Google Play-তে প্রকাশ করেছে Shashwat App। এতে অ্যাকাউন্ট নেই, বিজ্ঞাপন নেই, অ্যানালিটিক্স নেই, কেউ আপনার ওপর নজর রাখে না। তার মানে কী, এই পাতায় সেটাই বলা আছে।';

  @override
  String get privacyCollectTitle => 'আমরা কী তথ্য নিই';

  @override
  String get privacyCollectBody =>
      'আমরা কোনো ব্যক্তিগত তথ্য নিই না। বিক্রিও করি না, কাউকে দিইও না। কোথাও সাইন আপ করতে হয় না।';

  @override
  String get privacyPhoneTitle => 'আপনার ফোনে কী থাকে';

  @override
  String get privacyPhoneBody =>
      'আপনার সেটিংস, কতটা পড়েছেন, পছন্দের শ্লোক, মনে করানোর সময় আর ডাউনলোড করা অডিও শুধু আপনার ফোনেই থাকে। খোঁজার সময় যা লেখেন, তাও ফোনেই থাকে। এর কিছুই আমরা দেখতে পাই না। অ্যাপ মুছে দিলে বা তার স্টোরেজ খালি করলে সব মুছে যায়।';

  @override
  String get privacyListenTitle => 'শোনা';

  @override
  String get privacyListenBody =>
      'পড়া চলে ইন্টারনেট ছাড়াই। যখন আপনি শ্লোক শোনেন বা সব অডিও ডাউনলোড করেন, অ্যাপ আমাদের নিজেদের সার্ভার থেকে অডিও ফাইল আনে, সেটা চলে Cloudflare-এ। অনুরোধে ফাইলের নাম থাকে, আপনার নয়। যেকোনো ওয়েবসাইটের মতোই, ফাইল পাঠানোর জন্য Cloudflare আপনার IP ঠিকানা পায়। আমরা এসব অনুরোধের কোনো রেকর্ড রাখি না, আর তা দিয়ে কখনো আপনাকে চেনার চেষ্টা করি না।';

  @override
  String get privacyUpdatesTitle => 'অ্যাপের আপডেট';

  @override
  String get privacyUpdatesBody =>
      'নতুন সংস্করণ এসেছে কি না, অ্যাপ সেটা আপনার ফোনের Google Play-কে জিজ্ঞেস করে। এই কাজটা Google করে তার নিজের গোপনীয়তা নীতি মেনে।';

  @override
  String get privacyLinksTitle => 'হেল্পলাইন আর শেয়ার';

  @override
  String get privacyLinksBody =>
      'অনুভূতির পাতার হেল্পলাইন বোতাম আপনার ফোনের ডায়ালার বা findahelpline.com ওয়েবসাইট খোলে, যার নিজের গোপনীয়তা নীতি আছে। শ্লোকের ছবি তখনই যায় যখন আপনি নিজে শেয়ার করেন, আর যায় শুধু আপনার বেছে নেওয়া অ্যাপে। এ দুটোর কোনো খবরই আমরা পাই না।';

  @override
  String get privacyReminderTitle => 'রোজ মনে করানো';

  @override
  String get privacyReminderBody =>
      'রোজ মনে করানো চালু করলে আপনার ফোন নিজেই তার সময় ঠিক করে। কোথাও কিছু পাঠানো হয় না।';

  @override
  String get privacyChildrenTitle => 'ছোটরা';

  @override
  String get privacyChildrenBody =>
      'অ্যাপ কারও ব্যক্তিগত তথ্য নেয় না, ছোটদেরও নয়।';

  @override
  String get privacyChangesTitle => 'এই নীতি বদলালে';

  @override
  String get privacyChangesBody =>
      'এই নীতি বদলালে আমরা এই পাতা আর ওপরের তারিখ বদলে দেব।';

  @override
  String get privacyContactTitle => 'যোগাযোগ';

  @override
  String get privacyContactBody =>
      'গোপনীয়তা নিয়ে প্রশ্ন থাকলে লিখুন: shashwatgitaapp@gmail.com। আপনি লিখলে আপনার ইমেল ঠিকানা শুধু উত্তর দেওয়ার কাজেই লাগে। আপনি বললেই আমরা আপনার চিঠি মুছে দেব।';

  @override
  String get addressCopied => 'ঠিকানা কপি হয়েছে';

  @override
  String get listenContinuously => 'একটানা শুনুন';

  @override
  String get listenContinuouslyHint =>
      'একটার পর একটা শ্লোক: অধ্যায়ের শেষ পর্যন্ত, বা আজকের শ্লোক থেকে ৫ মিনিট। বন্ধ থাকলে প্রতিবার একটা শ্লোক।';

  @override
  String minutesLeft(String minutes) {
    return '$minutes মিনিট';
  }

  @override
  String get sleepTimerTitle => 'শোনা কখন থামবে?';

  @override
  String get stopAtChapterEnd => 'অধ্যায়ের শেষে';

  @override
  String stopInMinutes(String minutes) {
    return '$minutes মিনিট পরে';
  }

  @override
  String get stopInHour => '১ ঘণ্টা পরে';

  @override
  String get stopSheetNote =>
      'চলতি শ্লোকটা শেষ হবে, তারপর তানপুরা আস্তে থামবে।';

  @override
  String get listenChapter => 'পুরো অধ্যায় শুনুন';

  @override
  String listenChapterAbout(String minutes, String size) {
    return 'প্রায় $minutes মিনিট · $size';
  }

  @override
  String get hintListenOn =>
      'শুনুন চাপলে একটার পর একটা শ্লোক চলতে থাকে। চাইলে সেটিংসে বন্ধ করতে পারেন।';

  @override
  String playerMinutesLeft(String minutes) {
    return 'আর $minutes মিনিট · শাশ্বত';
  }

  @override
  String get daysTitle => '১৮ দিনে গীতা';

  @override
  String get daysCardText =>
      'রোজ একটা অধ্যায়, শুধু মূল শ্লোকগুলো। মাত্র কয়েক মিনিট।';

  @override
  String get daysStart => 'প্রথম দিন শুরু করুন';

  @override
  String daysDayOf(String day) {
    return 'দিন $day / ১৮';
  }

  @override
  String daysDay(String day) {
    return 'দিন $day';
  }

  @override
  String daysListen(String day) {
    return 'দিন $day শুনুন';
  }

  @override
  String get daysAll => '১৮ দিনের তালিকা দেখুন';

  @override
  String get daysOneDone => '১ দিন হয়েছে';

  @override
  String daysDone(String count) {
    return '$count দিন হয়েছে';
  }

  @override
  String daysReady(String day) {
    return 'দিন $day তৈরি আছে, যখন আপনার ইচ্ছে।';
  }

  @override
  String daysDayDone(String day) {
    return 'দিন $day শেষ';
  }

  @override
  String daysGoTo(String day) {
    return 'দিন $day খুলুন';
  }

  @override
  String get daysAllDone => '১৮ দিনই শেষ';

  @override
  String get daysStop => 'আপাতত থাক';

  @override
  String get daysStopped =>
      'আপনার দিনগুলো রাখা আছে। যখন ইচ্ছে অধ্যায় থেকে আবার শুরু করুন।';

  @override
  String get daysAgain => 'প্রথম দিন থেকে আবার শুরু করুন';

  @override
  String get daysFinishTitle => 'গীতার পুরো পথ হেঁটে এলেন';

  @override
  String get daysFinishText => '১৮টি অধ্যায়, আপনার নিজের সময়ে।';

  @override
  String get daysShare => 'শেয়ার করুন';

  @override
  String get daysShareText =>
      'আমি গীতার পুরো পথ হেঁটে এলাম, একটি একটি করে অধ্যায়।';

  @override
  String get daysEveryVerse => 'এবার প্রতিটি শ্লোক পড়ুন';
}
