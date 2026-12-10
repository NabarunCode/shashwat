# Content and translation review, round 1 (code 23)

## Verdict in three sentences
The words are in good shape: 161 keys in all three arb files, no missing keys, no placeholder mismatches, no em or en dashes in lib/ or arb files, and no hard-coded English in screens or widgets. The bundled data is clean (701 verses, no empty strings, no markup, no English inside hi/bn Plain). What is left is one live content bug (Faithful chip in hi/bn), one crisis-path gap (helpline not tappable), a naming clash the owner already flagged, and stale "coming soon" and picture copy.

## Keep (what works and must not be lost)
- Bengali digits through `context.digits()` on almost every number; Bengali Plain meanings read as Kolkata style (no Bangladeshi or sadhu forms found; sampled 20 verses plus word counts).
- Verse data: Sanskrit present for all 701, Plain present in en/hi/bn for all, `translation_sources` filled for each text.
- About the texts credits Besant (Madras, 1922, public domain), IIT Kanpur Sanskrit and the voice licences in plain words.
- CHANGELOG blocks for codes 21 and 22 are plain words, no dashes, 457 characters each (under 500).
- Feelings copy and the "Hard day?" entry are warm and short; helpline text is static and offline.

## Findings

### CON-01 Faithful chip in Hindi and Bengali shows Plain text plus a "not ready" note on every verse   [P1 major]  [effort S]
- Where: `lib/widgets/mode_switch.dart:7-12` (`shownModes` same for all languages); `lib/data/verse_text.dart:50-59`; `data/gita.json` (`translations.hi.faithful` and `translations.bn.faithful` are null for all 701 verses); note shown by `lib/screens/verse_screen.dart:470`, `:523`, `lib/screens/simple_home.dart:333`.
- Problem: a Hindi or Bengali reader taps "मूल के पास" / "মূলের কাছে", gets the Plain text, and a line saying "This mode is not ready for this verse yet, so another is shown." The chip promises something that never exists in hi/bn. The same happens for the "Everyday" fallback chain only if it is ever shown (hidden now).
- Why it matters: it looks broken on every verse, in two of three launch languages. The owner will find it by tapping the second chip.
- Change: make the chip list per language: `shownModesFor(lang)` returns `[sanskrit, faithful, plain, classic]` for en and `[sanskrit, plain, classic]` for hi/bn (derive it from data: show Faithful only if any verse has text in that language). Reset a saved `faithful` to `plain` when it is not shown (same as `translationMode` getter does for word/everyday, `lib/state/app_state.dart:88-98`). Also for `classic` in hi/bn: the 1922 text is English under a Hindi or Bengali screen; add no note (correct), but keep the chip label "1922".
- Test: widget test per language: chips present equal modes with text; no `fallbackMode` string on any hi/bn verse in any shown mode. Add to the golden set one hi and one bn verse page.

### CON-02 Helpline number cannot be tapped to call   [P1 major]  [effort S]
- Where: `lib/screens/feelings_screen.dart:138-142` (`SelectableText(l10n.helplineBody)`), arb key `helplineBody`.
- Problem: a person who has just picked "Grieving a loss" or "Anxious" must read, remember and dial 14416 or 1800-891-4416 by hand.
- Why it matters: this is the one line in the app that must work in a crisis; two taps beat copying digits.
- Change: keep the sentence, add one filled button under it "Call 14416" (hi "14416 पर कॉल करें", bn "14416-এ ফোন করুন") that opens `tel:14416`. Use `url_launcher` (no Google dependency, F-Droid safe) or a tiny platform intent. Keep digits Latin in bn so they match the dial pad. Add the new key to all three arbs.
- Number check: I could not verify 14416 / 1800-891-4416 online in this session (browser access was refused, so no web search was made). Both are the numbers I know for Tele-MANAS (Ministry of Health and Family Welfare, 24x7, toll free); the lead must re-verify against telemanas.mohfw.gov.in before release. Unverified.
- Test: tap opens dialer with `tel:14416` on a device; arb key present in en/hi/bn.

### CON-03 "Wisdom path" in Hindi and Bengali is the name of chapter 2   [P1 major]  [effort S]
- Where: `lib/l10n/app_hi.arb:84` ("ज्ञान-पथ"), `lib/l10n/app_bn.arb:84` ("জ্ঞানের পথ"); chapter 2 in `data/gita.json` chapters[1].name: hi "ज्ञान का मार्ग", bn "জ্ঞানের পথ" (identical to the bn path name). Chapters 3 and 12 are also "... पथ/মার্গ" ("कर्म का मार्ग", "भक्ति का मार्ग"). Also `read_screen.dart:313`, DESIGN.md lines 135, 149, 197.
- Problem: the reading-path switch and chapter 2 carry the same words; a Bengali reader sees "জ্ঞানের পথ" as both the shorter reading and the second chapter. "Path" is also overloaded by three chapter names.
- Why it matters: confusion about what the toggle does; the word "path" is taken.
- Change (one recommendation): name the Wisdom path by what it is, a short reading, parallel to "full text". English stays "Wisdom path" (no clash in en). hi `pathWisdom` = "सार-पाठ", bn `pathWisdom` = "সার-পাঠ". hi hint stays; bn hint stays ("গীতার মূল শিক্ষা..."). Keep `pathFull` "पूरा पाठ" / "পুরো পাঠ" so the pair reads "পুরো পাঠ | সার-পাঠ". Update the "· Wisdom path" label in `verse_screen.dart`/DESIGN.md via the same key. Log a dated D-entry (rename, Nabarun OK in chat per CLAUDE.md since it is visible text).
- Test: no `pathWisdom` value equals any chapter name in data (add a data test).

### CON-04 "About the texts" Pictures paragraph is out of date and silent on AI-made images   [P1 major]  [effort S]
- Where: arb `aboutPicturesBody` (all three), shown at `lib/screens/about_texts_screen.dart:44`.
- Problem: it says "Simple drawings made for this app. Picture cards for each verse come later." Every verse now has a picture (108 hand-checked cards, chapter murals for the rest, D26/D27 and changelog code 16-17). It does not say they are made with AI image tools (Qwen-Image, FLUX.1 schnell, Apache 2.0, D26/D36) or checked by hand, while the same screen is honest about AI voices.
- Why it matters: an honest licence page must not describe an old build; the owner's own "source and licence for everything" rule (CLAUDE.md Content rules).
- Change: en "The pictures are made for this app with image tools (Qwen-Image and FLUX.1 schnell, both Apache 2.0) and checked by hand. Krishna is shown only through symbols." hi "ये चित्र इस ऐप के लिए चित्र बनाने वाले उपकरणों (Qwen-Image और FLUX.1 schnell, दोनों Apache 2.0) से बनाए गए हैं और हाथ से जाँचे गए हैं। श्रीकृष्ण को केवल प्रतीकों से दिखाया गया है।" bn "ছবিগুলো এই অ্যাপের জন্য ছবি-বানানোর যন্ত্রে (Qwen-Image আর FLUX.1 schnell, দুটোই Apache 2.0) তৈরি, তারপর হাতে দেখে যাচাই করা। শ্রীকৃষ্ণকে শুধু প্রতীক দিয়ে দেখানো হয়েছে।" (Check wording of the tool names with the owner; model lists come from DECISIONS.md lines 315-336.)
- Test: reading the screen in each language matches DECISIONS D26/D36.

### CON-05 Same thing, different names across screens   [P2 minor]  [effort S]
- Where: arb keys `settingsMode` ("Reading mode") vs `switchToSimple`/`switchToFull` ("Simple view"/"Full view", D44 "two views"); `pathFull` ("Full reading") vs `switchToFull` ("Full view") vs `welcomeFullTitle` ("Full"). hi: `welcomeSimpleTitle` "सरल" / `welcomeFullTitle` "पूरा" vs `switchToSimple` "सरल रूप" / `switchToFull` "पूरा रूप". bn: `welcomeSimpleTitle` "সহজ" vs `switchToSimple` "সহজ পাঠ".
- Problem: "Full reading" (a path) and "Full view" (a view) sit in the same Settings list and mean different things; "mode" is used for view, for translation and for path ("Translation mode", "Reading mode", "Reading path").
- Why it matters: a careful reader cannot tell which control does what.
- Change: en `settingsMode` "Reading view" (hi "पढ़ने का रूप", bn "পড়ার রূপ"); en `pathFull` "Full text" (hi "पूरा पाठ", bn "পুরো পাঠ" already match). Make welcome titles equal the switch labels: hi "सरल रूप"/"पूरा रूप", bn "সহজ পাঠ"/"সব সুবিধা". Keep "Translation mode" for the five-way chip row.
- Test: grep of all three arbs: "view" appears only for Simple/Full.

### CON-06 Dead and stale strings still shipped   [P2 minor]  [effort S]
- Where: arb keys not referenced anywhere in lib (excluding generated files): `listenSoon` ("Listen · coming soon"), `audioSoon`, `cardsRecallSoon`, `navListen`, `navCards`, `textBigger`; `lib/screens/coming_soon.dart` (widget used nowhere) with `comingSoon`; test-build copy `sampleNotice`, `chapterNotBundled` (only shown for the sample data asset).
- Problem: translated "coming soon" text for a free finished app sits in three languages and can be wired back by accident; D17 already removed "Listen · coming soon".
- Why it matters: low now, but any screen that picks them up tells users a working feature is not ready.
- Change: delete the six unused keys from app_en/hi/bn.arb, delete `coming_soon.dart`, regenerate l10n. Keep `sampleNotice` and `chapterNotBundled` (they are for the sample asset).
- Test: script that fails CI when an arb key has no reference in lib/.

### CON-07 Play "What's new" exists only in English   [P2 minor]  [effort M]
- Where: `.github/workflows/build-aab.yml:78-79` writes `whatsnew/whatsnew-en-IN` only; `docs/CHANGELOG.md` has one English block per code.
- Problem: Hindi and Bengali readers (Play store language) see English release notes. D32 says "under 500 characters per language block", but only one language exists.
- Why it matters: two of the three launch languages get nothing in their own language.
- Change: add `hi` and `bn` lines under each CHANGELOG code (same bullets, each block under 500 characters), write `whatsnew-hi-IN` and `whatsnew-bn-BD` (Play's Bengali locale code is bn-BD as far as I know; unverified, check Play Console language list). Check length per block in the workflow.
- Test: workflow fails when any block is over 500 characters.

### CON-08 Small spelling and punctuation slips in hi and bn   [P3 polish]  [effort S]
- Where: `app_hi.arb` `hintLanguage` uses "हिन्दी" while `aboutAudioBody`, `fallbackEnglish`, welcome use "हिंदी"; `textSizeLevel` hi ends the first sentence with "." instead of "।" ("अक्षरों का आकार {level}. बदलने..."); bn `aboutPicturesBody` says "ছবির কার্ড" while the rest say "ছবি-কার্ড".
- Problem: the same word spelled two ways; a Latin full stop in Hindi.
- Why it matters: only a careful eye notices.
- Change: use "हिंदी" everywhere except the language picker label if it is shown in the script's own form; "{level}। बदलने के लिए छुएँ।"; "ছবি-কার্ড" everywhere.
- Test: grep.

### CON-09 Two numbers still show Western digits in Bengali   [P3 polish]  [effort S]
- Where: `lib/widgets/reading_controls.dart:74` (`textSizeLevel(level)` with `textScaleLabel` "1.25×") and `lib/screens/full_home.dart:236` (`chapterWheelLabel(finished.length)` int).
- Problem: screen-reader and tooltip text reads "লেখার মাপ 1.25×" and "১৮-র মধ্যে 5টা" while D-entry says "Bengali digits everywhere".
- Why it matters: only read-aloud users and long-press users meet it.
- Change: pass `context.digits(level)` and make `chapterWheelLabel` take a String like the other keys, call with `context.digits(finished.length)`.
- Test: bn golden or unit test of the semantic labels.

### CON-10 The 1922 text carries 23 em or en dashes under our "no dashes" rule   [P3 polish]  [effort S]
- Where: `data/gita.json`, `translations.en.classic` in 23 verses (Besant's original punctuation).
- Problem: the app copy rule is "no em dashes"; this is a quotation, so it is acceptable, but it is an undocumented exception.
- Why it matters: if the owner greps, he finds them and thinks the rule is broken.
- Change: write the exception in DECISIONS (Besant kept as printed, D8) and in the dataset check, or normalise to commas in `tools/dataset` with a note. Recommend the first (do not edit a public-domain quotation).
- Test: dash check on dataset excludes `classic`, with the exception written down.

## Compared with the brief's five code-22 misses
None of the five fall in the content area. The check that would have caught CON-01 and CON-06 is the one now missing: a per-language walk of every chip and every string key, with a CI test that fails on a fallback note or an unused key.

## Parked (belongs to another product or a later phase)
- Hindi and Bengali "Faithful" and "Everyday" translations (needed for CON-01 to become a feature rather than a hidden chip).
- Word-by-word meanings: `words` is empty for the checked verses (mode hidden by D23).
- Technical: Bengali audio gap for 15 verses is handled by `audioPartial`; copy is clear, behaviour belongs to Media.
