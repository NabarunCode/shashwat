import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/data/verse_text.dart';

void main() {
  final sample = VerseLibrary.parse(
    File('assets/data/verses.sample.json').readAsStringSync(),
    isSample: true,
  );

  test('sample file parses with chapters, verses and sources', () {
    expect(sample.chapters, hasLength(18));
    expect(sample.chapters.fold<int>(0, (n, c) => n + c.verseCount), 700);
    expect(sample.verses, isNotEmpty);
    expect(sample.byId('2.58')!.words, isNotEmpty);
    expect(sample.sources.map((s) => s.id), contains('sanskrit'));
  });

  test('verses sort in reading order and prev/next follow it', () {
    final ids = sample.verses.map((v) => v.id).toList();
    expect(ids.indexOf('2.70'), greaterThan(ids.indexOf('2.58')));
    expect(sample.next(sample.byId('2.57')!)!.id, '2.58');
    expect(sample.previous(sample.verses.first), isNull);
  });

  test('passage gives the bundled verses in range', () {
    final p = sample.passageOf(sample.byId('2.58')!).map((v) => v.id);
    expect(p, containsAllInOrder(['2.54', '2.55', '2.58', '2.70']));
    expect(p, isNot(contains('2.47')));
  });

  test('translation falls back to English, then to another mode', () {
    final v = sample.byId('2.58')!;
    final bn = textFor(v, TranslationMode.plain, ContentLanguage.bn);
    expect(bn.fallbackFrom, isNull);
    expect(bn.text, contains('কচ্ছপ'));
    final bnFaithful = textFor(v, TranslationMode.faithful, ContentLanguage.bn);
    expect(bnFaithful.fallbackFrom, isNotNull);
    expect(bnFaithful.text, isNotEmpty);
  });

  test('a verse with no translation, words or passage still works', () {
    final lib = VerseLibrary.parse('''
{"schema_version": 1, "sources": [{"id": "x", "title": "X", "licence": "PD"}],
 "chapters": [{"number": 13, "verse_count": 34}],
 "verses": [
  {"id": "13.1", "chapter": 13, "verse": 1, "devanagari": "इदं शरीरं",
   "translations": {"en": {"faithful": null, "plain": null, "everyday": null}},
   "words": [], "passage": null, "speaker_line": null, "sources": ["x"]},
  {"id": "13.0", "chapter": 13, "verse": 0, "extra": true, "devanagari": "प्रकृतिं"}
 ]}''');
    expect(lib.verses.first.id, '13.0');
    final v = lib.byId('13.1')!;
    expect(v.translations, isEmpty);
    expect(v.hasPassage, isFalse);
    expect(lib.passageOf(v), [v]);
    expect(
      textFor(v, TranslationMode.plain, ContentLanguage.hi).isEmpty,
      isTrue,
    );
    expect(
      textFor(v, TranslationMode.word, ContentLanguage.en).isWords,
      isTrue,
    );
    expect(
      textFor(v, TranslationMode.sanskrit, ContentLanguage.en).text,
      'इदं शरीरं',
    );
    // Today's verse skips verses outside the standard 700.
    expect(lib.today(DateTime(2027), DateTime(2027)).id, '13.1');
  });

  test('translation credit comes from translation_sources', () {
    final lib = VerseLibrary.parse('''
{"schema_version": 1,
 "sources": [{"id": "en-besant", "title": "Annie Besant, The Bhagavad-Gita (1922)", "licence": "PD"}],
 "verses": [{"id": "2.58", "chapter": 2, "verse": 58,
   "translations": {"en": {"faithful": "When, again, as a tortoise...", "plain": null}},
   "translation_sources": {"en": {"faithful": "en-besant"}}}]}''');
    final t = textFor(
      lib.verses.first,
      TranslationMode.plain,
      ContentLanguage.bn,
    );
    expect(t.sourceId, 'en-besant');
    expect(lib.source(t.sourceId)!.shortCredit, 'Annie Besant');
    expect(
      sample.source('shashwat-draft')!.shortCredit,
      'Shashwat draft, unreviewed',
    );
  });

  test('falls back to the classic translation last', () {
    final lib = VerseLibrary.parse('''
{"schema_version": 1, "verses": [{"id": "2.58", "chapter": 2, "verse": 58,
   "translations": {"en": {"faithful": null, "plain": null, "classic": "Besant text"}},
   "translation_sources": {"en": {"classic": "en-besant"}}}]}''');
    final t = textFor(
      lib.verses.first,
      TranslationMode.everyday,
      ContentLanguage.en,
    );
    expect(t.text, 'Besant text');
    expect(t.fallbackFrom, 'classic');
    expect(t.sourceId, 'en-besant');
  });

  test('today picks from wisdom verses when marked', () {
    final lib = VerseLibrary.parse(
      '''
{"schema_version": 1, "verses": [
  {"id": "1.1", "chapter": 1, "verse": 1, "kind": "question", "wisdom": false},
  {"id": "2.47", "chapter": 2, "verse": 47, "kind": "teaching", "wisdom": true}]}''',
    );
    expect(lib.byId('2.47')!.kind, 'teaching');
    for (var d = 0; d < 3; d++) {
      expect(lib.today(DateTime(2027, 1, 1 + d), DateTime(2027)).id, '2.47');
    }
  });

  test('groups are read together and never split', () {
    final lib = VerseLibrary.parse('''
{"schema_version": 1, "verses": [
  {"id": "1.3", "chapter": 1, "verse": 3, "translations": {"en": {"plain": "A."}}},
  {"id": "1.4", "chapter": 1, "verse": 4, "group": {"start": "1.4", "end": "1.6"}, "translations": {"en": {"plain": "B."}}},
  {"id": "1.5", "chapter": 1, "verse": 5, "group": {"start": "1.4", "end": "1.6"}, "translations": {"en": {"plain": "C."}}},
  {"id": "1.6", "chapter": 1, "verse": 6, "group": {"start": "1.4", "end": "1.6"}, "translations": {"en": {"plain": "D."}}},
  {"id": "1.7", "chapter": 1, "verse": 7, "group": null}]}''');
    final mid = lib.byId('1.5')!;
    expect(lib.groupOf(mid).map((v) => v.id), ['1.4', '1.5', '1.6']);
    expect(lib.nextGroup(mid)!.single.id, '1.7');
    expect(lib.previousGroup(lib.byId('1.7')!)!.first.id, '1.4');
    expect(
      textForGroup(
        lib.groupOf(mid),
        TranslationMode.plain,
        ContentLanguage.en,
      ).text,
      'B. C. D.',
    );
    final days = {
      for (var d = 0; d < 6; d++)
        lib.today(DateTime(2027, 1, 1 + d), DateTime(2027)).id,
    };
    expect(days, {'1.3', '1.4', '1.7'});
  });

  test('Wisdom path skips non-wisdom verses', () {
    final v = sample.byId('2.47')!;
    expect(sample.next(v)!.id, '2.54');
    expect(sample.next(v, wisdomOnly: true)!.id, '2.55');
    expect(
      sample.inChapter(2, wisdomOnly: true).map((v) => v.id),
      isNot(contains('2.54')),
    );
    expect(
      sample.pathVerses(wisdomOnly: true).length,
      sample.verses.length - 1,
    );
  });

  test('rejects an unknown schema version', () {
    expect(
      () => VerseLibrary.parse('{"schema_version": 2, "verses": []}'),
      throwsFormatException,
    );
  });
}
