// Every translation chip follows the chosen language (code 26 review,
// Nabarun 11 Dec 2026: "1922" showed English in Bengali, and Faithful in
// Hindi and Bengali only showed Plain with an apology). A chip shows in a
// language only when every entry has real text for it in that language.
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/verse_text.dart';
import 'package:shashwat/widgets/mode_switch.dart';

import 'support/ui_harness.dart';

void main() {
  for (final lang in ContentLanguage.values) {
    test('${lang.name}: every chip has its own text in ${lang.name}', () {
      for (final m in modesFor(lang)) {
        if (m == TranslationMode.sanskrit) continue;
        for (final v in realLibrary.verses) {
          final t = textFor(v, m, lang);
          expect(t.isEmpty, isFalse, reason: '${v.id} $m ${lang.name}');
          expect(
            t.fallbackFrom,
            isNull,
            reason: '${v.id}: $m in ${lang.name} shows another text',
          );
          expect(
            v.translations[lang.name]?[m.name],
            isNotNull,
            reason: '${v.id}: $m in ${lang.name} is not in ${lang.name}',
          );
        }
      }
    });
  }
}
