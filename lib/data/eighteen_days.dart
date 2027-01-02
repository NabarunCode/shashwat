import 'card_images.dart';
import 'models.dart';

/// The Gita in 18 days (D121): one chapter a day, five of its key verses.
///
/// Each id is a page: a single verse, or the first verse of a linked group.
/// Together a day's five tell the chapter's thread in order. None is on the
/// never-picked list of D88 (test/eighteen_days_test.dart). Draft picked by
/// Claude on 2 Jan 2027, pending review by our Sanskrit scholar.
const eighteenDays = <List<String>>[
  ['1.1', '1.20', '1.26', '1.31', '1.47'],
  ['2.7', '2.20', '2.22', '2.47', '2.70'],
  ['3.8', '3.9', '3.21', '3.37', '3.43'],
  ['4.7', '4.11', '4.18', '4.24', '4.38'],
  ['5.2', '5.10', '5.20', '5.22', '5.29'],
  ['6.5', '6.19', '6.26', '6.35', '6.40'],
  ['7.7', '7.8', '7.14', '7.16', '7.19'],
  ['8.7', '8.14', '8.17', '8.20', '8.22'],
  ['9.4', '9.22', '9.26', '9.27', '9.29'],
  ['10.8', '10.11', '10.20', '10.41', '10.42'],
  ['11.3', '11.12', '11.16', '11.45', '11.54'],
  ['12.2', '12.8', '12.13', '12.15', '12.18'],
  ['13.1', '13.7', '13.15', '13.27', '13.33'],
  ['14.5', '14.17', '14.19', '14.22', '14.26'],
  ['15.1', '15.3', '15.7', '15.12', '15.15'],
  ['16.1', '16.4', '16.5', '16.22', '16.24'],
  ['17.3', '17.8', '17.15', '17.16', '17.20'],
  ['18.46', '18.63', '18.66', '18.73', '18.78'],
];

/// The pages of [day], 1 to 18, which is also the chapter.
List<String> dayVerseIds(int day) => eighteenDays[day - 1];

/// Every page of the 18 days, to tell quickly whether a verse is one.
final eighteenDaysIds = {for (final d in eighteenDays) ...d};

/// The picture at the top of each day: the card of a verse in that chapter.
const _pictures = [
  '1.47', '2.47', '3.21', '4.38', '5.10', '6.19', '7.7', '8.17', '9.26', //
  '10.20', '11.12', '12.13', '13.33', '14.5', '15.1', '16.1', '17.20', '18.78',
];
String dayPictureId(int day) => _pictures[day - 1];
String dayPicture(int day) => cardImageAsset(dayPictureId(day))!;

/// A few sentences before each day's verses: where we are, and what to
/// listen for. Written for this app, pending the scholar's review.
const _intros = <String, List<String>>{
  'en': [
    'Two armies face each other. Arjuna, the great archer, asks Krishna to drive his chariot between them. He sees teachers, cousins and friends on both sides, and his courage leaves him. The Gita begins here, with a good person who does not know what to do.',
    'Arjuna asks for help, and Krishna begins to teach. What we truly are is never born and never dies. So do your work with care, and do not let worry about the result disturb your mind.',
    'If wisdom matters so much, why work at all? Krishna says no one can live without acting, so let your work be an offering. Then Arjuna asks what pushes people to do wrong, and Krishna names it: desire and anger.',
    'Krishna says that he comes into the world, age after age, whenever goodness fades. He also shows how to stay still inside while working, and why nothing makes us as pure as wisdom.',
    'Arjuna asks which is better, giving up work or doing it. Krishna says both lead to the same good, but it is better to work without clinging. Such a person is like a lotus leaf: water touches it and rolls away.',
    'This chapter is about meditation. Krishna describes a mind as steady as a lamp where no wind blows. Arjuna says his own mind is as wild as the wind. Krishna agrees that it is hard, and says that no sincere effort is ever lost.',
    'Krishna begins to speak about himself. He is the taste of water, the light of the sun and moon, and the thread that holds everything together. People turn to him for different reasons, and he calls them all good.',
    'What happens at the end of life? Krishna says we go towards what we have kept in our hearts. So it is good to remember him every day, in the middle of our work. Worlds come and go, but one thing does not end.',
    'Krishna shares what he calls the greatest secret, and it is simple. He is in everything, and he looks after those who love him. Even a leaf or a little water makes him happy, if it is given with love.',
    'Where can we see Krishna in the world? Arjuna asks him, and the answer is a long list of the best of everything, from the Himalaya to the season of spring. These five verses hold the heart of it.',
    'Arjuna asks to see Krishna as he truly is. He is given new eyes, and sees the whole universe in one form, bright as a thousand suns. It is too much for him, and he asks to have his friend back.',
    'A short and gentle chapter about love. Who is closer to Krishna: those who love him in a form, or those who seek the formless? Krishna answers, and then describes the people who are dear to him. They are kind, patient and calm.',
    'Krishna calls the body a field, and the one who knows it from within the knower of the field. Real knowledge, he says, begins with being humble, patient and honest. It ends in seeing the same Lord in everyone.',
    'Why are we clear one day, restless the next, and dull on another? Krishna describes three qualities in nature that pull at everyone. Arjuna asks how a person who has risen above them lives, and Krishna tells him.',
    'Krishna describes the world as a great tree growing upside down, its roots above and its branches below. We get caught in it, and letting go is the axe that frees us. The light that helps us see is already in every heart.',
    'Krishna describes two ways of being: one sets us free, the other ties us down. He tells Arjuna not to grieve, because his nature is divine. Then he names three gates that lead into the dark: desire, anger and greed.',
    'Arjuna asks about people who worship with faith but do not follow the scriptures. Krishna says a person is made of their faith. It shows in ordinary things: the food we like, the words we speak and the way we give.',
    'The last chapter gathers everything together. Your own work can be your worship. Krishna leaves the choice to Arjuna, and then makes him a loving promise. Arjuna, who could not hold his bow on the first day, is ready to stand.',
  ],
  'hi': [
    'दो सेनाएँ आमने-सामने खड़ी हैं। महान धनुर्धर अर्जुन श्रीकृष्ण से कहते हैं कि रथ को दोनों सेनाओं के बीच ले चलें। दोनों ओर गुरुओं, भाइयों और मित्रों को देखकर उनका साहस टूट जाता है। गीता यहीं से शुरू होती है, एक भले इंसान से, जो नहीं जानता कि क्या करे।',
    'अर्जुन मदद माँगते हैं, और श्रीकृष्ण सिखाना शुरू करते हैं। हमारा असली स्वरूप न जन्म लेता है, न मरता है। इसलिए अपना काम मन लगाकर करो, और फल की चिंता से मन को अशांत मत होने दो।',
    'अगर ज्ञान इतना बड़ा है, तो काम करें ही क्यों? श्रीकृष्ण कहते हैं कि कर्म के बिना कोई जी नहीं सकता, इसलिए अपने काम को अर्पण बना दो। फिर अर्जुन पूछते हैं कि इंसान से गलत काम कौन करवाता है, और श्रीकृष्ण बताते हैं: काम और क्रोध।',
    'श्रीकृष्ण कहते हैं कि जब-जब धर्म घटता है, तब-तब वे युग-युग में आते हैं। वे यह भी बताते हैं कि काम करते हुए भीतर से शांत कैसे रहें, और ज्ञान जैसा पवित्र करने वाला कुछ और क्यों नहीं है।',
    'अर्जुन पूछते हैं कि क्या बेहतर है, कर्म छोड़ना या कर्म करना। श्रीकृष्ण कहते हैं कि दोनों एक ही कल्याण तक ले जाते हैं, पर आसक्ति छोड़कर काम करना बेहतर है। ऐसा व्यक्ति कमल के पत्ते जैसा होता है: पानी छूता है और फिसल जाता है।',
    'यह अध्याय ध्यान के बारे में है। श्रीकृष्ण ऐसे मन की बात करते हैं जो बिना हवा की जगह रखे दीये की तरह स्थिर है। अर्जुन कहते हैं कि उनका मन तो हवा जैसा चंचल है। श्रीकृष्ण मानते हैं कि यह कठिन है, और कहते हैं कि सच्ची कोशिश कभी बेकार नहीं जाती।',
    'श्रीकृष्ण अपने बारे में बताना शुरू करते हैं। वे जल का स्वाद हैं, सूर्य और चंद्रमा का प्रकाश हैं, और वह धागा हैं जिसमें सब कुछ पिरोया है। लोग अलग-अलग कारणों से उनके पास आते हैं, और वे सबको भला कहते हैं।',
    'जीवन के अंत में क्या होता है? श्रीकृष्ण कहते हैं कि हम उसी की ओर जाते हैं जिसे हमने मन में बसाया है। इसलिए रोज़, अपने काम के बीच, उन्हें याद करना अच्छा है। संसार बनते और मिटते हैं, पर एक सत्ता कभी नहीं मिटती।',
    'श्रीकृष्ण वह बात बताते हैं जिसे वे सबसे बड़ा रहस्य कहते हैं, और वह बहुत सरल है। वे हर चीज़ में हैं, और जो उनसे प्रेम करते हैं उनका ध्यान रखते हैं। प्रेम से दिया एक पत्ता या थोड़ा-सा जल भी उन्हें प्रसन्न कर देता है।',
    'संसार में श्रीकृष्ण को कहाँ देखें? अर्जुन यही पूछते हैं, और उत्तर में हर श्रेष्ठ चीज़ की लंबी सूची मिलती है, हिमालय से लेकर वसंत ऋतु तक। इन पाँच श्लोकों में उसका सार है।',
    'अर्जुन श्रीकृष्ण को उनके असली रूप में देखना चाहते हैं। उन्हें दिव्य दृष्टि मिलती है, और वे एक ही रूप में सारा ब्रह्मांड देखते हैं, हज़ार सूर्यों जैसा चमकता हुआ। यह उनके लिए बहुत ज़्यादा है, और वे अपने मित्र को फिर उसी रूप में देखना चाहते हैं।',
    'प्रेम के बारे में एक छोटा और कोमल अध्याय। श्रीकृष्ण के अधिक निकट कौन है: जो उनके रूप से प्रेम करते हैं, या जो निराकार को खोजते हैं? श्रीकृष्ण उत्तर देते हैं, और फिर बताते हैं कि उन्हें कैसे लोग प्रिय हैं: दयालु, धैर्यवान और शांत।',
    'श्रीकृष्ण शरीर को एक क्षेत्र कहते हैं, और जो उसे भीतर से जानता है, उसे क्षेत्र का जानने वाला। वे कहते हैं कि सच्चा ज्ञान विनम्रता, धैर्य और सच्चाई से शुरू होता है, और सबमें एक ही ईश्वर को देखने तक पहुँचता है।',
    'कभी मन साफ़ होता है, कभी बेचैन, और कभी सुस्त। ऐसा क्यों? श्रीकृष्ण प्रकृति के तीन गुण बताते हैं, जो सबको खींचते हैं। अर्जुन पूछते हैं कि जो इनसे ऊपर उठ गया वह कैसे जीता है, और श्रीकृष्ण बताते हैं।',
    'श्रीकृष्ण संसार को एक बड़े उलटे पेड़ जैसा बताते हैं, जिसकी जड़ें ऊपर हैं और शाखाएँ नीचे। हम उसमें उलझ जाते हैं, और आसक्ति छोड़ना ही वह कुल्हाड़ी है जो हमें मुक्त करती है। जिस प्रकाश से हम देखते हैं, वह हर हृदय में पहले से है।',
    'श्रीकृष्ण दो तरह के स्वभाव बताते हैं: एक मुक्त करता है, दूसरा बाँधता है। वे अर्जुन से कहते हैं कि शोक मत करो, तुम्हारा स्वभाव दैवी है। फिर वे अंधकार की ओर ले जाने वाले तीन द्वार बताते हैं: काम, क्रोध और लोभ।',
    'अर्जुन उन लोगों के बारे में पूछते हैं जो श्रद्धा से पूजा करते हैं, पर शास्त्र की विधि नहीं मानते। श्रीकृष्ण कहते हैं कि मनुष्य अपनी श्रद्धा से बना है। वह रोज़ की बातों में दिखती है: जो भोजन हमें भाता है, जो शब्द हम बोलते हैं और जिस तरह हम देते हैं।',
    'अंतिम अध्याय सब कुछ एक साथ समेटता है। आपका अपना काम ही आपकी पूजा हो सकता है। श्रीकृष्ण निर्णय अर्जुन पर छोड़ते हैं, और फिर प्रेम से एक वचन देते हैं। पहले दिन जो अर्जुन धनुष भी नहीं पकड़ पा रहे थे, वे अब खड़े होने को तैयार हैं।',
  ],
  'bn': [
    'দুই সেনাদল মুখোমুখি। মহাবীর অর্জুন শ্রীকৃষ্ণকে বলেন রথটা দুই দলের মাঝখানে নিয়ে যেতে। দুদিকেই গুরু, ভাই আর বন্ধুদের দেখে তাঁর মন ভেঙে যায়। গীতার শুরু এখানেই, একজন ভালো মানুষকে নিয়ে, যিনি বুঝতে পারছেন না কী করবেন।',
    'অর্জুন সাহায্য চান, আর শ্রীকৃষ্ণ শেখাতে শুরু করেন। আমাদের আসল সত্তার জন্মও নেই, মৃত্যুও নেই। তাই নিজের কাজ মন দিয়ে করো, ফলের ভাবনায় মনকে অস্থির হতে দিয়ো না।',
    'জ্ঞানই যদি এত বড়, তবে কাজ করব কেন? শ্রীকৃষ্ণ বলেন, কাজ ছাড়া কেউ বাঁচতে পারে না, তাই কাজকেই নিবেদন করে তোলো। তারপর অর্জুন জানতে চান, মানুষকে দিয়ে ভুল কাজ কে করায়। শ্রীকৃষ্ণ তার নাম বলেন: কামনা আর রাগ।',
    'শ্রীকৃষ্ণ বলেন, যখনই ধর্ম ক্ষীণ হয়ে আসে, যুগে যুগে তিনি আসেন। কাজের মধ্যেও কীভাবে ভেতরে শান্ত থাকা যায়, সে কথাও তিনি বলেন। আর বলেন, জ্ঞানের মতো পবিত্র করে এমন কিছু আর নেই।',
    'অর্জুন জানতে চান কোনটা ভালো, কাজ ছেড়ে দেওয়া না কাজ করা। শ্রীকৃষ্ণ বলেন, দুটোই একই মঙ্গলে পৌঁছে দেয়, তবে আসক্তি ছেড়ে কাজ করাই ভালো। এমন মানুষ পদ্মপাতার মতো: জল ছোঁয়, আবার গড়িয়ে যায়।',
    'এই অধ্যায় ধ্যান নিয়ে। শ্রীকৃষ্ণ এমন এক মনের কথা বলেন, যা হাওয়া না-লাগা প্রদীপের শিখার মতো স্থির। অর্জুন বলেন, তাঁর মন তো হাওয়ার মতোই চঞ্চল। শ্রীকৃষ্ণ মেনে নেন যে কাজটা কঠিন, আর বলেন, সত্যিকারের চেষ্টা কখনও বৃথা যায় না।',
    'শ্রীকৃষ্ণ এবার নিজের কথা বলতে শুরু করেন। তিনি জলের স্বাদ, চাঁদ আর সূর্যের আলো, আর সেই সুতো যাতে সব কিছু গাঁথা। মানুষ নানা কারণে তাঁর কাছে আসে, আর তিনি সবাইকেই ভালো বলেন।',
    'জীবনের শেষে কী হয়? শ্রীকৃষ্ণ বলেন, যাকে আমরা মনে রেখেছি, তার দিকেই আমরা যাই। তাই রোজ, কাজের মাঝেই, তাঁকে মনে রাখা ভালো। কত জগৎ আসে যায়, কিন্তু একটি সত্তার শেষ নেই।',
    'শ্রীকৃষ্ণ যে কথাকে সবচেয়ে বড় রহস্য বলেন, সেটা খুব সহজ। তিনি সব কিছুর মধ্যে আছেন, আর যারা তাঁকে ভালোবাসে তাদের দেখে রাখেন। ভালোবেসে দিলে একটা পাতা বা একটু জলেও তিনি খুশি।',
    'এই জগতে শ্রীকৃষ্ণকে কোথায় দেখব? অর্জুন ঠিক এটাই জানতে চান। উত্তরে আসে সব সেরা জিনিসের এক লম্বা তালিকা, হিমালয় থেকে বসন্ত ঋতু পর্যন্ত। এই পাঁচটি শ্লোকে আছে তার মূল কথা।',
    'অর্জুন শ্রীকৃষ্ণকে তাঁর আসল রূপে দেখতে চান। তিনি দিব্যদৃষ্টি পান, আর একটি রূপের মধ্যেই গোটা বিশ্ব দেখেন, হাজার সূর্যের মতো উজ্জ্বল। এত কিছু তিনি সইতে পারেন না, নিজের চেনা বন্ধুকেই আবার ফিরে পেতে চান।',
    'ভালোবাসা নিয়ে ছোট, কোমল একটি অধ্যায়। কে শ্রীকৃষ্ণের বেশি কাছের: যারা তাঁকে রূপে ভালোবাসে, না যারা নিরাকারকে খোঁজে? শ্রীকৃষ্ণ উত্তর দেন, তারপর বলেন কেমন মানুষ তাঁর প্রিয়। তারা দয়ালু, ধৈর্যশীল আর শান্ত।',
    'শ্রীকৃষ্ণ শরীরকে বলেন একটা ক্ষেত্র, আর যে তাকে ভেতর থেকে জানে, সে সেই ক্ষেত্রের জ্ঞাতা। তিনি বলেন, সত্যিকারের জ্ঞানের শুরু নম্রতা, ধৈর্য আর সততায়। আর তার শেষ সবার মধ্যে একই ঈশ্বরকে দেখায়।',
    'কোনও দিন মন পরিষ্কার, কোনও দিন অস্থির, আবার কোনও দিন ভারী লাগে কেন? শ্রীকৃষ্ণ প্রকৃতির তিনটি গুণের কথা বলেন, যা সবাইকে টানে। অর্জুন জানতে চান, যে এদের ছাড়িয়ে উঠেছে সে কেমনভাবে বাঁচে। শ্রীকৃষ্ণ তা বলেন।',
    'শ্রীকৃষ্ণ বলেন, সংসার যেন একটা বিশাল উল্টো গাছ, শিকড় ওপরে আর ডালপালা নীচে। আমরা তাতে জড়িয়ে পড়ি, আর আসক্তি ছাড়াই সেই কুড়ুল যা আমাদের মুক্ত করে। যে আলোয় আমরা দেখি, তা প্রতিটি হৃদয়ে আগে থেকেই আছে।',
    'শ্রীকৃষ্ণ দুই রকম স্বভাবের কথা বলেন: একটা মুক্তি দেয়, অন্যটা বেঁধে রাখে। অর্জুনকে তিনি বলেন দুঃখ না করতে, কারণ তাঁর স্বভাব দৈবী। তারপর অন্ধকারে নিয়ে যাওয়ার তিনটি দরজার নাম বলেন: কামনা, রাগ আর লোভ।',
    'যারা শ্রদ্ধা নিয়ে পুজো করে কিন্তু শাস্ত্রের নিয়ম মানে না, অর্জুন তাদের কথা জানতে চান। শ্রীকৃষ্ণ বলেন, মানুষ তার শ্রদ্ধা দিয়েই গড়া। রোজকার জিনিসেই তা বোঝা যায়: কী খেতে ভালোবাসি, কীভাবে কথা বলি আর কীভাবে দান করি।',
    'শেষ অধ্যায়ে সব কথা এক হয়ে আসে। নিজের কাজই হতে পারে পুজো। শ্রীকৃষ্ণ সিদ্ধান্ত ছেড়ে দেন অর্জুনের ওপর, তারপর ভালোবেসে একটি কথা দেন। প্রথম দিন যে অর্জুন ধনুক ধরে রাখতে পারছিলেন না, তিনি এখন উঠে দাঁড়াতে তৈরি।',
  ],
};

String dayIntro(int day, ContentLanguage lang) =>
    (_intros[lang.name] ?? _intros['en']!)[day - 1];
