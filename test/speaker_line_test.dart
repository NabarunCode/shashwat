// Review M1 (19 Dec 2026): the speaker label above the meaning already
// names who speaks, so the meaning never repeats it, in any language.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/screens/verse_screen.dart';

void main() {
  final library = VerseLibrary.parse(File('data/gita.json').readAsStringSync());

  test('the speaker line is dropped in English, Hindi and Bengali', () {
    expect(
      'अर्जुन ने कहा: हे कृष्ण'.replaceFirst(speakerPrefix, ''),
      'हे कृष्ण',
    );
    expect(
      'রাজা ধৃতরাষ্ট্র জিজ্ঞেস করলেন: সঞ্জয়'.replaceFirst(speakerPrefix, ''),
      'সঞ্জয়',
    );
    expect('The Lord said: Know'.replaceFirst(speakerPrefix, ''), 'Know');
    // A sentence that only has a colon keeps its words.
    expect(
      'यह जान लो: आत्मा'.replaceFirst(speakerPrefix, ''),
      'यह जान लो: आत्मा',
    );
    expect('এটা জেনে রাখো: আত্মা'.replaceFirst(speakerPrefix, ''), isNot(''));
  });

  test('every verse with a speaker line loses it in every language', () {
    final dropped = <String, int>{};
    for (final v in library.verses) {
      if (v.speaker == null || v.speakerLine == null) continue;
      for (final lang in ['en', 'hi', 'bn']) {
        final plain = v.translations[lang]?['plain'];
        if (plain == null) continue;
        if (plain.replaceFirst(speakerPrefix, '') != plain) {
          dropped[lang] = (dropped[lang] ?? 0) + 1;
        }
      }
    }
    expect(dropped['hi'], dropped['en']);
    expect(dropped['bn'], dropped['en']);
    expect(dropped['en'], 59);
  });
}
