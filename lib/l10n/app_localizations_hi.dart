// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'शाश्वत';

  @override
  String get playerAppLine => 'शाश्वत · भगवद्गीता';

  @override
  String get welcomeTitle => 'आप कैसे पढ़ना चाहेंगे?';

  @override
  String get welcomeSimpleTitle => 'सरल';

  @override
  String get welcomeSimpleBody =>
      'बड़े अक्षर, एक भाषा। बस सुनें, पिछला और अगला।';

  @override
  String get welcomeFullTitle => 'पूरा';

  @override
  String get welcomeFullBody =>
      'अनुवाद के तरीके, अध्याय-चक्र और बहुत कुछ, धीरे-धीरे सामने आएगा।';

  @override
  String get welcomeChangeLater => 'इसे आप कभी भी सेटिंग्स में बदल सकते हैं।';

  @override
  String get languageLabel => 'भाषा';

  @override
  String get navToday => 'आज का श्लोक';

  @override
  String get navRead => 'पढ़ें';

  @override
  String get navListen => 'सुनें';

  @override
  String get navCards => 'कार्ड';

  @override
  String get navFeelings => 'भाव';

  @override
  String get translationMode => 'अनुवाद का तरीका';

  @override
  String get modeSanskrit => 'संस्कृत';

  @override
  String get modeWord => 'शब्द';

  @override
  String get modeFaithful => 'मूल के पास';

  @override
  String get modePlain => 'सीधी भाषा';

  @override
  String get modeEveryday => 'रोज़मर्रा';

  @override
  String get listenSoon => 'सुनें · जल्द आ रहा है';

  @override
  String get listen => 'सुनें';

  @override
  String chaptersDone(String done, String total) {
    return '$total में से $done';
  }

  @override
  String get chaptersWord => 'अध्याय';

  @override
  String nowChapter(String name) {
    return 'अभी: $name';
  }

  @override
  String chapterWheelLabel(int done) {
    return 'अध्याय-चक्र: 18 में से $done अध्याय पूरे';
  }

  @override
  String get thisWeek => 'इस सप्ताह';

  @override
  String rhythmDays(String done) {
    return '5 में से $done';
  }

  @override
  String rhythmNeed(int left, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'दिन। $count दिन और, सप्ताह पूरा।',
      one: 'दिन। एक दिन और, सप्ताह पूरा।',
      zero: 'दिन। यह सप्ताह पूरा हुआ।',
    );
    return '$_temp0';
  }

  @override
  String cardsCount(String count, String total) {
    return '$total में से $count चित्र-कार्ड';
  }

  @override
  String get cardsRecallSoon => 'याद करने का खेल जल्द आएगा';

  @override
  String get audioSoon =>
      'सुनने की सुविधा जल्द आ रही है। एक-एक अध्याय करके डाउनलोड होगी।';

  @override
  String get noTranslationYet => 'इस श्लोक का अनुवाद तैयार हो रहा है।';

  @override
  String get fallbackEnglish =>
      'हिंदी अनुवाद पर काम चल रहा है, इसलिए अभी अंग्रेज़ी में दिखाया गया है।';

  @override
  String get fallbackMode =>
      'इस श्लोक के लिए यह तरीका अभी तैयार नहीं, इसलिए दूसरा दिखाया गया है।';

  @override
  String get wordsNotReady => 'इस श्लोक के शब्दार्थ तैयार हो रहे हैं।';

  @override
  String get speakerArjuna => 'अर्जुन ने कहा:';

  @override
  String get speakerKrishna => 'श्रीकृष्ण ने कहा:';

  @override
  String get speakerSanjaya => 'संजय ने कहा:';

  @override
  String get speakerDhritarashtra => 'धृतराष्ट्र ने कहा:';

  @override
  String verseTitle(String id) {
    return 'श्लोक $id';
  }

  @override
  String chapterTitle(String number) {
    return 'अध्याय $number';
  }

  @override
  String chapterVerses(String count) {
    return '$count श्लोक';
  }

  @override
  String get chapterNotBundled =>
      'इस अध्याय के श्लोक अभी इस टेस्ट संस्करण में नहीं हैं।';

  @override
  String get previousVerse => 'पिछला';

  @override
  String get nextVerse => 'अगला';

  @override
  String readFullPassage(String start, String end) {
    return 'पूरा पाठ पढ़ें ($start से $end)';
  }

  @override
  String passageTitle(String start, String end) {
    return 'पाठ $start से $end';
  }

  @override
  String get textBigger => 'अक्षरों का आकार बदलें';

  @override
  String get todayLabel => 'आज का श्लोक';

  @override
  String get greetNetaji => 'नेताजी जयंती';

  @override
  String get greetRepublicDay => 'गणतंत्र दिवस की शुभकामनाएँ';

  @override
  String get greetSaraswatiPuja => 'सरस्वती पूजा की शुभकामनाएँ';

  @override
  String get greetShivaratri => 'महाशिवरात्रि की शुभकामनाएँ';

  @override
  String get greetHoli => 'होली की शुभकामनाएँ';

  @override
  String get greetRamNavami => 'राम नवमी की शुभकामनाएँ';

  @override
  String get greetJanmashtami => 'जन्माष्टमी की शुभकामनाएँ';

  @override
  String get greetDurgaPuja => 'दुर्गा पूजा की शुभकामनाएँ';

  @override
  String get greetVijayaDashami => 'विजयादशमी की शुभकामनाएँ';

  @override
  String get greetDiwali => 'दीपावली की शुभकामनाएँ';

  @override
  String get greetGitaJayanti => 'गीता जयंती की शुभकामनाएँ';

  @override
  String get verseLabel => 'श्लोक';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get settingsMode => 'रूप';

  @override
  String get phoneLanguage => 'फ़ोन की भाषा';

  @override
  String get revealAll => 'सभी सुविधाएँ अभी दिखाएँ';

  @override
  String get revealAllHint =>
      'टेस्टर्स के लिए। आम तौर पर लय 3 दिन बाद और कार्ड एक सप्ताह बाद दिखते हैं।';

  @override
  String get sampleNotice =>
      'टेस्ट संस्करण: केवल कुछ नमूना श्लोक। अनुवाद अभी जाँचे नहीं गए हैं।';

  @override
  String get sourcesTitle => 'स्रोत और लाइसेंस';

  @override
  String get sanskritHeading => 'संस्कृत';

  @override
  String get romanHeading => 'रोमन लिपि';

  @override
  String get wordMeanings => 'शब्दार्थ';

  @override
  String get meaningHeading => 'अर्थ';

  @override
  String pictureLabel(String id) {
    return 'श्लोक $id का चित्र-कार्ड';
  }

  @override
  String get promiseLine =>
      'हमेशा मुफ़्त। न विज्ञापन, न खाता, न ट्रैकिंग। पढ़ना बिना इंटरनेट चलता है।';

  @override
  String translationCredit(String name) {
    return 'अनुवाद: $name';
  }

  @override
  String get switchToSimple => 'सरल रूप';

  @override
  String get switchToFull => 'पूरा रूप';

  @override
  String verseRange(String start, String end) {
    return '$start से $end';
  }

  @override
  String verseRangeEnd(String end) {
    return 'से $end';
  }

  @override
  String groupNote(String range) {
    return 'साथ में पढ़ें: $range';
  }

  @override
  String get themeLabel => 'हल्का या गहरा';

  @override
  String get themePhone => 'फ़ोन जैसा';

  @override
  String get themeDark => 'गहरा';

  @override
  String get themeLight => 'हल्का';

  @override
  String get pathLabel => 'पढ़ने का रास्ता';

  @override
  String get pathFull => 'हर श्लोक';

  @override
  String get pathWisdom => 'मूल सीख';

  @override
  String get pathFullHint => 'हर श्लोक, क्रम से, कथा के साथ।';

  @override
  String get pathWisdomHint =>
      'गीता की मूल सीख, युद्ध के दृश्य के बिना। छोटा पाठ।';

  @override
  String chapterVersesOf(String shown, String total) {
    return '$total में से $shown श्लोक';
  }

  @override
  String get showFullVerse => 'पूरा श्लोक देखें';

  @override
  String get showLessVerse => 'कम दिखाएँ';

  @override
  String get alwaysFullSanskrit => 'हमेशा पूरा संस्कृत श्लोक दिखाएँ';

  @override
  String get alwaysFullSanskritHint =>
      'नहीं तो पहले अर्थ, और संस्कृत की एक पंक्ति दिखेगी।';

  @override
  String get updateAvailable => 'शाश्वत का नया संस्करण तैयार है।';

  @override
  String get updateNow => 'अपडेट करें';

  @override
  String get updateLater => 'बाद में';

  @override
  String get updateDownloading => 'अपडेट डाउनलोड हो रहा है। पढ़ते रहें।';

  @override
  String get updateReady =>
      'अपडेट डाउनलोड हो गया। इस्तेमाल के लिए फिर से खोलें।';

  @override
  String get updateRestart => 'फिर से खोलें';

  @override
  String textSizeLevel(String level) {
    return 'अक्षरों का आकार $level. बदलने के लिए छुएँ।';
  }

  @override
  String continueAt(String id) {
    return '$id से आगे पढ़ें';
  }

  @override
  String get continueWhere => 'जहाँ छोड़ा था, वहीं से पढ़ें';

  @override
  String get favourites => 'पसंदीदा';

  @override
  String get addFavourite => 'पसंदीदा में जोड़ें';

  @override
  String get removeFavourite => 'पसंदीदा से हटाएँ';

  @override
  String get favouritesEmpty => 'किसी भी श्लोक पर तारा छूकर उसे यहाँ रखें।';

  @override
  String get swipeHint => 'अगला श्लोक देखने के लिए स्वाइप करें';

  @override
  String get feelingsIntro =>
      'आज का दिन भारी है? जो सही लगे, चुनिए। हर एक में तीन श्लोक हैं।';

  @override
  String get feelAnxious => 'चिंता या घबराहट';

  @override
  String get feelGrieving => 'किसी को खोने का दुख';

  @override
  String get feelAngry => 'गुस्सा';

  @override
  String get feelOverwhelmed => 'सब कुछ बहुत भारी लग रहा है';

  @override
  String get feelLost => 'राह नहीं सूझ रही';

  @override
  String get feelTired => 'थकान और उदासी';

  @override
  String get helplineTitle => 'अभी किसी से बात करनी है?';

  @override
  String get helplineBody =>
      'टेली-मानस, भारत सरकार की मुफ़्त मानसिक स्वास्थ्य हेल्पलाइन, 24 घंटे खुली है: 14416 या 1800-891-4416।';

  @override
  String get hardDay => 'दिन भारी है? एक श्लोक खोजिए';

  @override
  String get aboutTexts => 'पाठ कहाँ से हैं';

  @override
  String get aboutSanskritTitle => 'संस्कृत';

  @override
  String get aboutSanskritBody =>
      'संस्कृत पाठ आईआईटी कानपुर की गीता सुपरसाइट से है, एक दूसरे संस्करण से मिलाकर जाँचा गया। यह प्राचीन है और सबके लिए खुला है। बांग्ला और रोमन लिपि इसी से यह ऐप बनाता है।';

  @override
  String get aboutOursTitle => 'मूल के पास और सीधी भाषा';

  @override
  String get aboutOursBody =>
      'हमारा अपना अनुवाद, इस ऐप के लिए संस्कृत से लिखा गया, जिसे कोई भी फिर से उपयोग कर सकता है। यह मसौदा है, अभी एक संस्कृत विद्वान इसे देख रही हैं। कोई ग़लती दिखे तो लिखिए: shashwatgitaapp@gmail.com';

  @override
  String get aboutClassicTitle => '1922 का अनुवाद';

  @override
  String get aboutClassicBody =>
      'एनी बेसेंट का अंग्रेज़ी अनुवाद, मद्रास, 1922। यह सार्वजनिक क्षेत्र (पब्लिक डोमेन) में है।';

  @override
  String get aboutPicturesTitle => 'चित्र';

  @override
  String get aboutPicturesBody =>
      'प्रसिद्ध श्लोकों के चित्र-कार्ड, और बाकी श्लोकों पर उस अध्याय के वक्ता का चित्र। खुले इमेज मॉडल (Apache 2.0) से बनाए गए, हर चित्र हाथ से जाँचा गया। कृष्ण केवल प्रतीकों से दिखाए गए हैं, जैसे बाँसुरी।';

  @override
  String get readToday => 'आज पढ़ लिया';

  @override
  String tomorrowVerse(String id) {
    return 'कल: $id';
  }

  @override
  String versesReadOf(String done, String total) {
    return '$total में से $done श्लोक पढ़े';
  }

  @override
  String weekDayKept(String day) {
    return '$day: पढ़ा';
  }

  @override
  String weekDayOpen(String day) {
    return '$day: अभी नहीं';
  }

  @override
  String get welcomeNotSure => 'तय नहीं कर पा रहे? सरल से शुरू कीजिए।';

  @override
  String get modeClassic => '1922';

  @override
  String get showRoman => 'श्लोक रोमन लिपि में भी दिखाएँ';

  @override
  String get showRomanHint =>
      'संस्कृत के नीचे एक पंक्ति, उच्चारण में मदद के लिए।';

  @override
  String get chaptersButton => 'अध्याय';

  @override
  String get feelExam => 'परीक्षा से पहले';

  @override
  String get feelHurt => 'किसी अपने ने दुख दिया';

  @override
  String get hintLanguage =>
      'भाषा बदलने के लिए यहाँ छुएँ: English, বাংলা, हिन्दी';

  @override
  String get hintTextSize =>
      'अक्षर बड़े करने के लिए यहाँ छुएँ, या दो उँगलियों से फैलाएँ';

  @override
  String get showTipsAgain => 'सुझाव दिखाएँ';

  @override
  String get showTipsAgainHint =>
      'स्वाइप, भाषा और अक्षरों के आकार के छोटे संकेत। सब देख लेने पर अपने-आप बंद हो जाएगा।';

  @override
  String get tipsWillShow => 'सुझाव फिर से दिखेंगे।';

  @override
  String get listenLoading => 'ऑडियो आ रहा है';

  @override
  String listenLoadingPercent(String percent) {
    return 'ऑडियो आ रहा है $percent%';
  }

  @override
  String get listenPause => 'रोकें';

  @override
  String get listenResume => 'आगे सुनें';

  @override
  String get lowVolume => 'आवाज़ बहुत धीमी है। सुनने के लिए वॉल्यूम बढ़ाएँ।';

  @override
  String get audioOffline =>
      'इस अध्याय का ऑडियो पाने के लिए एक बार इंटरनेट से जुड़ें। पढ़ना अब भी चलता है।';

  @override
  String get audioFailed =>
      'अभी ऑडियो नहीं आ सका। थोड़ी देर बाद फिर कोशिश करें।';

  @override
  String get audioPartial =>
      'इस श्लोक का कुछ ऑडियो अभी तैयार नहीं है। बाकी सुनाई देगा।';

  @override
  String get sanskritAudio => 'संस्कृत श्लोक';

  @override
  String get sanskritSpoken => 'सामान्य पाठ';

  @override
  String get sanskritChant => 'सस्वर पाठ';

  @override
  String get sanskritOff => 'बंद, केवल अर्थ';

  @override
  String get bedOn => 'हल्की पृष्ठभूमि ध्वनि';

  @override
  String get bedOnHint => 'आवाज़ के नीचे धीमे बजती है।';

  @override
  String get bedVolume => 'पृष्ठभूमि की आवाज़';

  @override
  String get downloadAll => 'सारा ऑडियो डाउनलोड करें';

  @override
  String get downloadAllHint => 'बिना इंटरनेट सुनने के लिए।';

  @override
  String get downloadNeedsInternet =>
      'सारा ऑडियो डाउनलोड करने के लिए इंटरनेट से जुड़ें।';

  @override
  String get deleteAudio => 'डाउनलोड किया ऑडियो हटाएँ';

  @override
  String get audioDeleted => 'डाउनलोड किया ऑडियो हटा दिया।';

  @override
  String downloadingAudio(String percent) {
    return 'ऑडियो डाउनलोड हो रहा है: $percent%';
  }

  @override
  String audioSpaceUsed(String size) {
    return 'इस फ़ोन पर $size जगह';
  }

  @override
  String get aboutAudioTitle => 'ऑडियो';

  @override
  String get aboutAudioBody =>
      'ये आवाज़ें हमारे अपने पाठ से कंप्यूटर द्वारा बनाई गई हैं और फिर कान से जाँची गई हैं। बोला गया संस्कृत, अंग्रेज़ी और हिंदी: AI4Bharat का Indic Parler-TTS (Apache 2.0)। संस्कृत सस्वर पाठ: IISc के प्रो. प्रथोष ए पी का Vagdhenu, उन्हीं की आवाज़ में (Apache 2.0)। बांग्ला: ऐप बनाने वाले की अपनी आवाज़, AI4Bharat के IndicF5 से (MIT)।';

  @override
  String appVersion(String name, String code) {
    return 'संस्करण $name (कोड $code)';
  }

  @override
  String get reminderLabel => 'रोज़ का रिमाइंडर';

  @override
  String get reminderSwitch => 'दिन में एक बार याद दिलाएँ';

  @override
  String get reminderHint => 'आज का श्लोक नोटिफ़िकेशन में आएगा।';

  @override
  String get reminderTime => 'समय';

  @override
  String get reminderRule =>
      '3 दिन न खोलें तो एक दिन छोड़कर आएगा, 7 दिन बाद बंद हो जाएगा।';

  @override
  String get reminderAction => 'पढ़ें';

  @override
  String get reminderBlocked =>
      'शाश्वत के नोटिफ़िकेशन बंद हैं। फ़ोन की सेटिंग में चालू करें।';

  @override
  String get shareFailed => 'शेयर नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get shareVerse => 'शेयर करें';

  @override
  String get shareAppLine => 'शाश्वत ऐप में पढ़ें:';

  @override
  String shareTitle(String id) {
    return 'भगवद्गीता $id';
  }

  @override
  String downloadAllSizeMeaning(String language, String size) {
    return '$language, लगभग $size';
  }

  @override
  String downloadAllSize(String language, String size) {
    return '$language + संस्कृत, लगभग $size';
  }

  @override
  String get downloadOnMobile =>
      'मोबाइल डेटा पर डाउनलोड हो रहा है। इसे “और सेटिंग” में बदल सकते हैं।';

  @override
  String get downloadAnyNetwork => 'वाई-फ़ाई या मोबाइल डेटा पर।';

  @override
  String downloadedOf(String done, String total) {
    return 'लगभग $total में से $done';
  }

  @override
  String get downloadPause => 'रोकें';

  @override
  String get downloadResume => 'फिर शुरू करें';

  @override
  String get downloadStop => 'बंद करें';

  @override
  String downloadWaiting(String percent) {
    return 'इंटरनेट का इंतज़ार: $percent%';
  }

  @override
  String downloadWaitingWifi(String percent) {
    return 'वाई-फ़ाई का इंतज़ार: $percent%';
  }

  @override
  String downloadPaused(String percent) {
    return 'रुका हुआ: $percent%';
  }

  @override
  String get downloadComplete => 'सारा ऑडियो अब इस फ़ोन पर है।';

  @override
  String downloadSomeMissing(String count) {
    return '$count फ़ाइलें डाउनलोड नहीं हो सकीं। फिर कोशिश करने के लिए \"सारा ऑडियो डाउनलोड करें\" दबाएँ।';
  }

  @override
  String get advancedTitle => 'और सेटिंग';

  @override
  String get advancedHint =>
      'मोबाइल डेटा, संस्कृत पंक्तियाँ, सुझाव, ऑडियो हटाना';

  @override
  String get downloadOnLabel => 'अध्याय का ऑडियो किस पर डाउनलोड हो';

  @override
  String get networkWifiOnly => 'केवल वाई-फ़ाई';

  @override
  String get networkMobile => 'वाई-फ़ाई + मोबाइल डेटा';

  @override
  String get networkHint =>
      'मोबाइल डेटा पर आपका चुना श्लोक और अगले 3 श्लोक ही आते हैं। पूरा अध्याय वाई-फ़ाई पर आता है, जब तक आप मोबाइल डेटा न चुनें।';

  @override
  String get todayEachDay => 'हर दिन आज के श्लोक से शुरू करें';

  @override
  String get todayEachDayHint =>
      'सरल दृश्य: नया दिन आज के श्लोक से शुरू होता है, साथ में वहाँ लौटने का लिंक जहाँ आप थे।';

  @override
  String get mobileDataNote =>
      'मोबाइल डेटा पर अगले 3 श्लोक ही आते हैं। पूरा अध्याय वाई-फ़ाई पर आएगा।';

  @override
  String get helplineIndia =>
      'टेली-मानस, भारत सरकार की मुफ़्त मानसिक स्वास्थ्य हेल्पलाइन, 24 घंटे खुली है।';

  @override
  String callNumber(String number) {
    return '$number पर कॉल करें';
  }

  @override
  String get helplineWorld =>
      '100 से ज़्यादा देशों में मुफ़्त, गोपनीय हेल्पलाइन।';

  @override
  String get findHelpline => 'अपने पास की हेल्पलाइन खोजें';

  @override
  String get opensHelplineSite => 'findahelpline.com खुलेगा';

  @override
  String get searchHint => 'शब्द या श्लोक, जैसे 2.47';

  @override
  String get searchOneVerse => '1 श्लोक';

  @override
  String get searchNone =>
      'कोई श्लोक नहीं मिला। कोई और शब्द या श्लोक संख्या लिखें, जैसे 2.47';

  @override
  String get clearSearch => 'खोज मिटाएँ';

  @override
  String get privacyTitle => 'गोपनीयता नीति';

  @override
  String get privacyIntroTitle => 'Shashwat: Bhagavad Gita Daily';

  @override
  String get privacyIntroBody =>
      'आख़िरी बदलाव: 22 दिसंबर 2026\n\nशाश्वत Android के लिए भगवद्गीता का एक मुफ़्त ऐप है, जिसे Google Play पर Shashwat App ने प्रकाशित किया है। इसमें न खाता है, न विज्ञापन, न एनालिटिक्स, न ट्रैकिंग। इसका मतलब क्या है, यह पन्ना बताता है।';

  @override
  String get privacyCollectTitle => 'हम क्या इकट्ठा करते हैं';

  @override
  String get privacyCollectBody =>
      'हम कोई निजी जानकारी इकट्ठा नहीं करते। न हम उसे बेचते हैं, न किसी को देते हैं, और कहीं साइन अप भी नहीं करना पड़ता।';

  @override
  String get privacyPhoneTitle => 'आपके फ़ोन पर क्या रहता है';

  @override
  String get privacyPhoneBody =>
      'आपकी सेटिंग्स, पढ़ने की प्रगति, पसंदीदा श्लोक, याद दिलाने का समय और डाउनलोड किया हुआ ऑडियो सिर्फ़ आपके फ़ोन पर रहता है। खोज में लिखे शब्द भी फ़ोन पर ही रहते हैं। हम इनमें से कुछ नहीं देख सकते। ऐप हटाने या उसका स्टोरेज साफ़ करने पर यह सब मिट जाता है।';

  @override
  String get privacyListenTitle => 'सुनना';

  @override
  String get privacyListenBody =>
      'पढ़ना बिना इंटरनेट चलता है। जब आप श्लोक सुनते हैं या पूरा ऑडियो डाउनलोड करते हैं, तो ऐप हमारे अपने सर्वर से ऑडियो फ़ाइलें लाता है, जो Cloudflare पर चलता है। इस अनुरोध में फ़ाइल का नाम होता है, आपका नहीं। किसी भी वेबसाइट की तरह, फ़ाइल भेजने के लिए Cloudflare को आपका IP पता मिलता है। हम इन अनुरोधों का कोई रिकॉर्ड नहीं रखते और इनसे आपकी पहचान कभी नहीं करते।';

  @override
  String get privacyUpdatesTitle => 'ऐप के अपडेट';

  @override
  String get privacyUpdatesBody =>
      'ऐप आपके फ़ोन के Google Play से पूछता है कि नया संस्करण आया है या नहीं। यह काम Google अपनी गोपनीयता नीति के अनुसार करता है।';

  @override
  String get privacyLinksTitle => 'हेल्पलाइन और शेयर करना';

  @override
  String get privacyLinksBody =>
      'भावनाओं वाले पन्ने के हेल्पलाइन बटन आपके फ़ोन का डायलर या findahelpline.com वेबसाइट खोलते हैं, जिसकी अपनी गोपनीयता नीति है। श्लोक की तस्वीर तभी भेजी जाती है जब आप ख़ुद शेयर करें, और सिर्फ़ उसी ऐप को जिसे आप चुनें। हमें इन दोनों की कोई ख़बर नहीं मिलती।';

  @override
  String get privacyReminderTitle => 'रोज़ की याद';

  @override
  String get privacyReminderBody =>
      'अगर आप रोज़ की याद चालू करते हैं, तो आपका फ़ोन ख़ुद उसका समय तय करता है। कहीं कुछ नहीं भेजा जाता।';

  @override
  String get privacyChildrenTitle => 'बच्चे';

  @override
  String get privacyChildrenBody =>
      'ऐप किसी की भी निजी जानकारी इकट्ठा नहीं करता, बच्चों की भी नहीं।';

  @override
  String get privacyChangesTitle => 'इस नीति में बदलाव';

  @override
  String get privacyChangesBody =>
      'अगर यह नीति बदलती है, तो हम यह पन्ना और ऊपर की तारीख़ बदल देंगे।';

  @override
  String get privacyContactTitle => 'संपर्क';

  @override
  String get privacyContactBody =>
      'गोपनीयता से जुड़े सवाल: shashwatgitaapp@gmail.com। आप हमें लिखें, तो आपका ईमेल पता सिर्फ़ जवाब देने के काम आता है। आप जब कहें, हम आपका संदेश मिटा देंगे।';

  @override
  String get addressCopied => 'पता कॉपी हो गया';

  @override
  String get listenContinuously => 'लगातार सुनें';

  @override
  String get listenContinuouslyHint =>
      'एक के बाद एक श्लोक: अध्याय के अंत तक, या आज के श्लोक से 5 मिनट। बंद: हर बार एक श्लोक।';

  @override
  String minutesLeft(String minutes) {
    return '$minutes मिनट';
  }

  @override
  String get sleepTimerTitle => 'सुनना कब रुके?';

  @override
  String get stopAtChapterEnd => 'अध्याय के अंत में';

  @override
  String stopInMinutes(String minutes) {
    return '$minutes मिनट में';
  }

  @override
  String get stopInHour => '1 घंटे में';

  @override
  String get stopSheetNote =>
      'चल रहा श्लोक पूरा होगा, फिर तानपूरा धीरे से थमेगा।';

  @override
  String get listenChapter => 'यह अध्याय सुनें';

  @override
  String listenChapterAbout(String minutes, String size) {
    return 'लगभग $minutes मिनट · $size';
  }

  @override
  String get hintListenOn =>
      'सुनें दबाने पर एक के बाद एक श्लोक चलते रहते हैं। चाहें तो सेटिंग्स में बंद कर सकते हैं।';

  @override
  String playerMinutesLeft(String minutes) {
    return '$minutes मिनट बाकी · शाश्वत';
  }

  @override
  String get daysTitle => '18 दिनों में गीता';

  @override
  String get daysCardText => 'हर दिन एक अध्याय, केवल मुख्य श्लोक। बस कुछ मिनट।';

  @override
  String get daysStart => 'पहला दिन शुरू करें';

  @override
  String daysDayOf(String day) {
    return 'दिन $day / 18';
  }

  @override
  String daysDay(String day) {
    return 'दिन $day';
  }

  @override
  String daysListen(String day) {
    return 'दिन $day सुनें';
  }

  @override
  String get daysAll => 'सभी 18 दिन देखें';

  @override
  String get daysOneDone => '1 दिन पूरा';

  @override
  String daysDone(String count) {
    return '$count दिन पूरे';
  }

  @override
  String daysReady(String day) {
    return 'दिन $day तैयार है, जब भी आप चाहें।';
  }

  @override
  String daysDayDone(String day) {
    return 'दिन $day पूरा';
  }

  @override
  String daysGoTo(String day) {
    return 'दिन $day पर चलें';
  }

  @override
  String get daysAllDone => 'सभी 18 दिन पूरे';

  @override
  String get daysStop => 'अभी के लिए रोकें';

  @override
  String get daysStopped =>
      'आपके दिन सुरक्षित हैं। जब चाहें, अध्याय से फिर शुरू करें।';

  @override
  String get daysAgain => 'पहले दिन से फिर शुरू करें';

  @override
  String get daysFinishTitle => 'आपने पूरी गीता की यात्रा कर ली';

  @override
  String get daysFinishText => '18 अध्याय, आपकी अपनी गति से।';

  @override
  String get daysShare => 'शेयर करें';

  @override
  String get daysShareText =>
      'मैंने पूरी गीता की यात्रा की, एक-एक अध्याय करके।';

  @override
  String get daysEveryVerse => 'अब हर श्लोक पढ़ें';
}
