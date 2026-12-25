// Words light up with the voice (D82): timings, which word is marked, and
// readable colours in both themes.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/audio/word_times.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/verse_text.dart';
import 'package:shashwat/theme.dart';
import 'package:shashwat/widgets/bleed.dart';
import 'package:shashwat/widgets/spoken_text.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles, verse;
import 'support/ui_harness.dart' show realLibrary;

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// A backend that reports where it is, driven by the test.
class _TimedBackend extends FakeBackend implements AudioPositions {
  _TimedBackend() : super(verseLength: const Duration(seconds: 5));
  final _pos = StreamController<Duration>.broadcast();
  void at(int ms) => _pos.add(Duration(milliseconds: ms));
  @override
  Stream<Duration> get positions => _pos.stream;
}

void main() {
  test('the word lit is the last one that has started', () {
    const t = [20, 50, 90, 140]; // three words, ending at 1.4 s
    expect(WordTimes.wordAt(t, const Duration(milliseconds: 100)), isNull);
    expect(WordTimes.wordAt(t, const Duration(milliseconds: 200)), 0);
    expect(WordTimes.wordAt(t, const Duration(milliseconds: 499)), 0);
    expect(WordTimes.wordAt(t, const Duration(milliseconds: 500)), 1);
    expect(WordTimes.wordAt(t, const Duration(milliseconds: 1390)), 2);
    expect(WordTimes.wordAt(t, const Duration(milliseconds: 1400)), isNull);
  });

  test('timings measured on another file are not used', () {
    final w = WordTimes.parse('{"en": {"2.47": [1234, 20, 50, 90]}}');
    expect(w.times('en', '2.47', 1234), [20, 50, 90]);
    expect(w.times('en', '2.47', 1235), isNull);
    expect(w.times('hi', '2.47', 1234), isNull);
  });

  // 13 Bengali verses had none until 25 Dec 2026, and only one line said so.
  test('every verse has times for every word, in all three languages', () {
    final times = WordTimes.parse(File(WordTimes.asset).readAsStringSync());
    final raw = jsonDecode(
      File(WordTimes.asset).readAsStringSync(),
    ) as Map<String, dynamic>;
    final missing = <String>[];
    for (final lang in ContentLanguage.values) {
      for (final v in realLibrary.verses) {
        final plain = plainsOf([v], lang)[v.id];
        final bytes = ((raw[lang.name] as Map)[v.id] as List?)?.first as int?;
        final t = bytes == null ? null : times.times(lang.name, v.id, bytes);
        final words = plain?.trim().split(RegExp(r'\s+')).length;
        if (t == null || t.length != (words ?? -1) + 1) {
          missing.add('${lang.name} ${v.id}');
          continue;
        }
        for (var i = 1; i < t.length; i++) {
          expect(t[i], greaterThanOrEqualTo(t[i - 1]), reason: v.id);
        }
      }
    }
    expect(missing, isEmpty);
  });

  // The Bengali meanings re-recorded on 25 Dec 2026: phones hold the old file
  // or the new one, and words light up with both.
  test('every re-recorded Bengali verse has times for its new file', () {
    final raw = jsonDecode(
      File(WordTimes.asset).readAsStringSync(),
    ) as Map<String, dynamic>;
    final times = WordTimes.parse(File(WordTimes.asset).readAsStringSync());
    final old = raw['bn'] as Map, fresh = raw['bn+'] as Map;
    for (final v in realLibrary.verses) {
      final t = (fresh[v.id] as List).cast<int>();
      expect(t.first, isNot((old[v.id] as List).first), reason: v.id);
      expect(times.times('bn', v.id, t.first), t.sublist(1), reason: v.id);
      final plain = plainsOf([v], ContentLanguage.bn)[v.id]!;
      final words = plain.trim().split(RegExp(r'\s+')).length;
      expect(t.length, words + 2, reason: v.id);
      for (var i = 2; i < t.length; i++) {
        expect(t[i], greaterThan(t[i - 1]), reason: v.id);
      }
    }
  });

  group('which word is marked', () {
    const plain = 'Arjuna said: Krishna, I will not fight.';
    SpokenText view(String shown, {Map<String, String>? plains}) => SpokenText(
      pieces: [
        SpokenPiece(shown, plains: plains ?? {'1.1': plain}),
      ],
      lang: 'en',
      style: const TextStyle(),
    );
    String? marked(SpokenText v, int i, {String lang = 'en'}) {
      final r = v.debugRange(SpokenWord('1.1', lang, i));
      final text = v.pieces.map((p) => p.text).join();
      return r == null ? null : text.substring(r.$1, r.$2);
    }

    test('the whole Plain text', () {
      expect(marked(view(plain), 0), 'Arjuna');
      expect(marked(view(plain), 3), 'I');
    });
    test('with the speaker line left out', () {
      final v = view('Krishna, I will not fight.');
      expect(marked(v, 0), isNull);
      expect(marked(v, 2), 'Krishna,');
      expect(marked(v, 6), 'fight.');
    });
    test('a group shown as one text', () {
      final v = view(
        'First verse here. Second verse there.',
        plains: {'1.1': 'Second verse there.'},
      );
      expect(marked(v, 1), 'verse');
    });
    test('another translation (Faithful, 1922) or language marks nothing', () {
      expect(marked(view('Krishna, I shall not fight at all.'), 3), isNull);
      expect(marked(view(plain), 0, lang: 'hi'), isNull);
    });
  });

  test('marked and coming words stay readable in both themes', () {
    for (final dark in [true, false]) {
      Palette.isDark = dark;
      final text = Palette.textBright;
      for (final worst in [const Color(0xFF000000), const Color(0xFFFFFFFF)]) {
        final card = Color.alphaBlend(
          Palette.ground.withValues(alpha: Bleed.cardAlpha(dark)),
          worst,
        );
        final tint = Color.alphaBlend(spokenTint(dark: dark), card);
        final ahead = Color.alphaBlend(
          text.withValues(alpha: spokenAheadAlpha),
          card,
        );
        final where = '${dark ? 'dark' : 'light'} over $worst';
        expect(_contrast(text, tint), greaterThanOrEqualTo(4.5), reason: where);
        expect(
          _contrast(ahead, card),
          greaterThanOrEqualTo(4.5),
          reason: where,
        );
      }
    }
    Palette.isDark = true;
  });

  // Also when the meaning is the first and only file (D104).
  for (final voice in SanskritVoice.values) {
    test(
      'Listen follows the words of the meaning file only (${voice.name})',
      () async {
        final tmp = Directory.systemTemp.createTempSync('spoken');
        addTearDown(() => tmp.deleteSync(recursive: true));
        final files = serverFiles([
          'sa-spoken/02/2.47.opus',
          'sa-chant/02/2.47.opus',
          'en/02/2.47.opus',
        ]);
        final bytes = files['en/02/2.47.opus']!.length;
        final backend = _TimedBackend();
        final listen = ListenController(
          store: AudioStore(root: tmp, fetcher: FakeFetcher(files)),
          backend: backend,
          chapterVerseIds: (_) => ['2.47'],
          wordTimes: WordTimes.parse('{"en": {"2.47": [$bytes, 20, 50, 90]}}'),
        );
        final seen = <SpokenWord?>[];
        listen.spokenWord.addListener(() => seen.add(listen.spokenWord.value));
        final played = listen.toggle(
          [verse('2.47')],
          lang: ContentLanguage.en,
          settings: _Settings()..sanskritVoice = voice,
        );
        // FakeBackend reports every item at once: the meaning file is last.
        await Future<void>.delayed(const Duration(milliseconds: 300));
        backend.at(600);
        await Future<void>.delayed(Duration.zero);
        expect(listen.spokenWord.value, const SpokenWord('2.47', 'en', 1));
        await listen.stop();
        await played.catchError((_) {});
        expect(listen.spokenWord.value, isNull);
        expect(seen, contains(const SpokenWord('2.47', 'en', 1)));
      },
    );
  }
}

class _Settings implements ListenSettings {
  @override
  SanskritVoice sanskritVoice = SanskritVoice.spoken;
  @override
  bool bedOn = false;
  @override
  double bedVolume = 1;
}
