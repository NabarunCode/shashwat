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
      'अनुवाद के तरीके, शब्दार्थ, अध्याय-चक्र और बहुत कुछ, धीरे-धीरे सामने आएगा।';

  @override
  String get welcomeChangeLater => 'इसे आप कभी भी सेटिंग्स में बदल सकते हैं।';

  @override
  String get languageLabel => 'भाषा';

  @override
  String get navToday => 'आज';

  @override
  String get navRead => 'पढ़ें';

  @override
  String get navListen => 'सुनें';

  @override
  String get navCards => 'कार्ड';

  @override
  String get navFeelings => 'भाव';

  @override
  String todayBadge(String id) {
    return 'आज · $id';
  }

  @override
  String get translationMode => 'अनुवाद का तरीका';

  @override
  String get tapToSwitch => 'बदलने के लिए छुएँ';

  @override
  String get modeSanskrit => 'संस्कृत';

  @override
  String get modeWord => 'शब्द';

  @override
  String get modeFaithful => 'मूल के पास';

  @override
  String get modePlain => 'सरल';

  @override
  String get modeEveryday => 'रोज़मर्रा';

  @override
  String get listenSoon => 'सुनें · जल्द आ रहा है';

  @override
  String get listen => 'सुनें';

  @override
  String get readTheVerse => 'श्लोक पढ़ें';

  @override
  String continueReading(String start, String end) {
    return 'पाठ जारी रखें: $start से $end';
  }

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
  String rhythmNeed(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'दिन। $left दिन और, सप्ताह पूरा।',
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
  String get audioSoon => 'ऑडियो अगले संस्करण में अध्याय डाउनलोड के साथ आएगा।';

  @override
  String get comingSoon => 'यह अगले संस्करण में आएगा।';

  @override
  String get noTranslationYet => 'इस श्लोक का अनुवाद तैयार हो रहा है।';

  @override
  String get fallbackEnglish =>
      'आपकी भाषा में अभी तैयार नहीं, इसलिए अंग्रेज़ी में दिखाया गया है।';

  @override
  String get fallbackMode =>
      'इस श्लोक के लिए यह तरीका अभी तैयार नहीं, इसलिए दूसरा दिखाया गया है।';

  @override
  String get wordsNotReady => 'इस श्लोक के शब्दार्थ तैयार हो रहे हैं।';

  @override
  String get speakerArjuna => 'अर्जुन ने कहा';

  @override
  String get speakerKrishna => 'श्रीकृष्ण ने कहा';

  @override
  String get speakerSanjaya => 'संजय ने कहा';

  @override
  String get speakerDhritarashtra => 'धृतराष्ट्र ने कहा';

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
  String get verseLabel => 'श्लोक';

  @override
  String get backToToday => 'आज के श्लोक पर लौटें';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get settingsMode => 'ऐप कैसा दिखे';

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
      'हमेशा मुफ़्त। न विज्ञापन, न खाता, न ट्रैकिंग। बिना इंटरनेट चलता है।';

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
  String get pathFull => 'पूरा पाठ';

  @override
  String get pathWisdom => 'ज्ञान-पथ';

  @override
  String get pathFullHint => 'हर श्लोक, क्रम से, कथा के साथ।';

  @override
  String get pathWisdomHint => 'सिर्फ़ सीख देने वाले श्लोक, क्रम से। छोटा पाठ।';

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
  String get browseVerses => 'सभी अध्याय और श्लोक';

  @override
  String get swipeHint => 'अगले या पिछले श्लोक के लिए बाएँ या दाएँ सरकाएँ।';
}
