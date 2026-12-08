import 'models.dart';

/// One line per chapter: where we are in the story, or what it teaches.
/// Shown on Today and the Read tab (D23). Draft, written for this app,
/// pending the Sanskrit scholar's review.
const _notes = <String, List<String>>{
  'en': [
    'Arjuna sees his teachers and kin in both armies and lays down his bow.',
    'Krishna begins to teach: the Self never dies; act with a steady mind.',
    'Why act at all? Work done as an offering, without selfish desire.',
    'Krishna comes age after age; action done with knowledge sets us free.',
    'Giving up action, or acting without clinging, and the peace it brings.',
    'How to sit, steady the mind and meditate. The mind is friend and foe.',
    'Krishna describes his own nature and the people who turn to him.',
    'What lasts beyond death, and what a person remembers at the end.',
    'The most secret teaching: Krishna is in all, and accepts even a leaf given with love.',
    'Krishna names his glories: he is the best of every kind of thing.',
    "Arjuna asks to see Krishna's universal form, and trembles at it.",
    'The path of devotion, and the qualities of a person dear to Krishna.',
    'The body is a field, and the Self is the one who knows it.',
    'Goodness, passion and dullness: the three qualities, and rising above them.',
    'The world as an upside-down tree, and the Supreme Person.',
    'The qualities that free us and the qualities that bind us.',
    'Three kinds of faith, food, worship and giving.',
    'The summing up: let go, take refuge, and do not grieve.',
  ],
  'bn': [
    'দুই সেনাদলে গুরু আর আত্মীয়দের দেখে অর্জুন ধনুক নামিয়ে রাখেন।',
    'শ্রীকৃষ্ণের উপদেশ শুরু: আত্মার মৃত্যু নেই, স্থির মনে কাজ করো।',
    'কাজ কেন করব? স্বার্থ ছেড়ে, নিবেদন হিসেবে কাজ।',
    'যুগে যুগে শ্রীকৃষ্ণ আসেন; জ্ঞান নিয়ে করা কাজ মুক্তি দেয়।',
    'কাজ ছেড়ে দেওয়া, না আসক্তি ছেড়ে কাজ করা, আর তার শান্তি।',
    'কীভাবে বসে মন স্থির করে ধ্যান করতে হয়। মন বন্ধুও, শত্রুও।',
    'শ্রীকৃষ্ণ নিজের স্বরূপ আর তাঁর কাছে আসা মানুষদের কথা বলেন।',
    'মৃত্যুর পরে কী থাকে, আর শেষ সময়ে মানুষ কী মনে রাখে।',
    'সবচেয়ে গোপন কথা: শ্রীকৃষ্ণ সবার মধ্যে, ভালোবেসে দেওয়া একটা পাতাও নেন।',
    'শ্রীকৃষ্ণ তাঁর বিভূতির কথা বলেন: সব কিছুর সেরাটা তিনিই।',
    'অর্জুন শ্রীকৃষ্ণের বিশ্বরূপ দেখতে চান, দেখে কেঁপে ওঠেন।',
    'ভক্তির পথ, আর শ্রীকৃষ্ণের প্রিয় মানুষের গুণ।',
    'শরীর একটা ক্ষেত্র, আর যে তাকে জানে, সে-ই আত্মা।',
    'সত্ত্ব, রজ, তম: তিন গুণ, আর কীভাবে তাদের ছাড়িয়ে ওঠা যায়।',
    'সংসার যেন একটা উল্টো গাছ, আর পুরুষোত্তম।',
    'যে গুণ মুক্তি দেয় আর যে গুণ বেঁধে রাখে।',
    'তিন রকমের শ্রদ্ধা, খাবার, পুজো আর দান।',
    'শেষ কথা: সব ছেড়ে শরণ নাও, দুঃখ কোরো না।',
  ],
  'hi': [
    'दोनों सेनाओं में गुरुओं और स्वजनों को देखकर अर्जुन धनुष रख देते हैं।',
    'श्रीकृष्ण का उपदेश शुरू: आत्मा कभी नहीं मरती, स्थिर मन से कर्म करो।',
    'कर्म क्यों करें? स्वार्थ छोड़कर, अर्पण के भाव से कर्म।',
    'श्रीकृष्ण युग-युग में आते हैं; ज्ञान के साथ किया कर्म मुक्त करता है।',
    'कर्म छोड़ना या आसक्ति छोड़कर कर्म करना, और उससे मिलने वाली शांति।',
    'बैठकर मन को स्थिर करना और ध्यान। मन मित्र भी है, शत्रु भी।',
    'श्रीकृष्ण अपने स्वरूप और अपनी ओर आने वाले लोगों की बात करते हैं।',
    'मृत्यु के बाद क्या रहता है, और अंत समय मनुष्य क्या याद करता है।',
    'सबसे गुप्त बात: श्रीकृष्ण सबमें हैं, प्रेम से दिया एक पत्ता भी स्वीकार करते हैं।',
    'श्रीकृष्ण अपनी विभूतियाँ बताते हैं: हर चीज़ में सबसे श्रेष्ठ वही हैं।',
    'अर्जुन श्रीकृष्ण का विश्वरूप देखना चाहते हैं, और देखकर काँप उठते हैं।',
    'भक्ति का मार्ग, और श्रीकृष्ण को प्रिय व्यक्ति के गुण।',
    'शरीर एक क्षेत्र है, और उसे जानने वाला आत्मा है।',
    'सत्त्व, रज, तम: तीन गुण, और उनसे ऊपर उठना।',
    'संसार एक उलटा पेड़ है, और पुरुषोत्तम।',
    'वे गुण जो मुक्त करते हैं और वे जो बाँधते हैं।',
    'तीन तरह की श्रद्धा, भोजन, पूजा और दान।',
    'सार: सब छोड़कर शरण लो, शोक मत करो।',
  ],
};

/// The note for [chapter] (1 to 18) in [lang], or null.
String? chapterNote(int chapter, ContentLanguage lang) {
  final list = _notes[lang.name] ?? _notes['en']!;
  return chapter >= 1 && chapter <= list.length ? list[chapter - 1] : null;
}
