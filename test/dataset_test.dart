import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/data/verse_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the app bundles the real dataset, not the sample', () async {
    final lib = await VerseLibrary.load();
    expect(lib.isSample, isFalse);
    expect(lib.verses.length, greaterThan(700));
  });

  test('the real dataset loads and every verse has text to show', () {
    final lib = VerseLibrary.parse(File('data/gita.json').readAsStringSync());
    expect(lib.verses.where((v) => !v.extra), hasLength(700));
    expect(lib.chapters, hasLength(18));
    for (final v in lib.verses) {
      expect(v.devanagari, isNotNull, reason: v.id);
      final t = textFor(v, TranslationMode.plain, ContentLanguage.en);
      expect(t.isEmpty, isFalse, reason: v.id);
      if (t.sourceId != null) {
        expect(lib.source(t.sourceId), isNotNull, reason: v.id);
      }
    }
    expect(lib.source('en-besant')!.shortCredit, 'Annie Besant, 1922');
    final today = lib.today(DateTime(2027), DateTime(2027));
    expect(today.wisdom, isNot(false));
  });
}
