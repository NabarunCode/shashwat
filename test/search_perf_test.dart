// Verse search must never make typing lag (D86: performance over features).
// Host timings; a phone is slower, so the budget leaves room for about 4x.
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/search/verse_search.dart';

import 'support/ui_harness.dart';

void main() {
  test('search: the background build never holds a frame', () async {
    final search = VerseSearch.of(realLibrary);
    // The first build also pays for the test VM's JIT compiling the code,
    // which a release phone build (AOT) never does: measure the second.
    await search.warmInBackground(ContentLanguage.en);
    final sw = Stopwatch()..start();
    await search.warmInBackground(ContentLanguage.bn);
    final us = [for (final d in search.sliceTimes) d.inMicroseconds]..sort();
    final typical = us[us.length * 9 ~/ 10];
    // ignore: avoid_print
    print(
      'background build: ${us.length} slices, 9 in 10 under '
      '$typical us, longest ${us.last} us, '
      '${sw.elapsedMilliseconds} ms in all',
    );
    expect(search.ready(ContentLanguage.bn), isTrue);
    // A 60 Hz frame is 16 ms. Slices stay far below it, with room for a
    // phone being a few times slower; one slice may meet a garbage
    // collection on a busy test machine, but never a whole frame.
    expect(typical, lessThan(2000));
    expect(us.last, lessThan(16000));
  });

  test('search: index build and every key press stay within budget', () {
    final search = VerseSearch.of(realLibrary);
    final warm = Stopwatch()..start();
    for (final lang in ContentLanguage.values) {
      search.warm(lang);
    }
    warm.stop();
    final typed = {
      ContentLanguage.en: ['anger', 'karma', 'duty', 'the', '2.47', 'zzzz'],
      ContentLanguage.hi: ['क्रोध', 'कर्म', 'मन', '२.४७'],
      ContentLanguage.bn: ['রাগ', 'মন', 'কর্ম', '২.৪৭', 'krodha'],
    };
    // Warm the JIT the way a reader warms the app, then measure.
    for (final e in typed.entries) {
      for (final w in e.value) {
        search.run(w, e.key);
      }
    }
    var worst = Duration.zero;
    var worstKey = '';
    for (final e in typed.entries) {
      for (final word in e.value) {
        for (var i = 1; i <= word.length; i++) {
          final q = word.substring(0, i);
          // Best of three, so a garbage collection or a busy test machine
          // is not counted as the search being slow.
          var best = const Duration(days: 1);
          for (var r = 0; r < 3; r++) {
            final sw = Stopwatch()..start();
            search.run(q, e.key);
            if (sw.elapsed < best) best = sw.elapsed;
          }
          if (best > worst) {
            worst = best;
            worstKey = '${e.key.name} "$q"';
          }
        }
      }
    }
    // ignore: avoid_print
    print(
      'search index (3 languages): ${warm.elapsedMilliseconds} ms; '
      'worst key press: ${worst.inMicroseconds} us ($worstKey)',
    );
    expect(warm.elapsedMilliseconds, lessThan(150));
    expect(worst.inMicroseconds, lessThan(4000));
  });

  test('search finds words at word starts, numbers, Sanskrit', () {
    final s = VerseSearch.of(realLibrary);
    List<String> ids(String q, ContentLanguage l) => [
      for (final v in s.run(q, l)) v.id,
    ];
    expect(ids('2.47', ContentLanguage.en), ['2.47']);
    expect(ids('২.৪৭', ContentLanguage.bn), ['2.47']);
    expect(ids('2 47', ContentLanguage.hi), ['2.47']);
    expect(ids('99.1', ContentLanguage.en), isEmpty);
    expect(ids('anger', ContentLanguage.en), contains('2.62'));
    expect(ids('anger', ContentLanguage.en), isNot(contains('3.35')));
    expect(ids('রাগ', ContentLanguage.bn), contains('2.56'));
    expect(ids('karmanyevadhikaras', ContentLanguage.en), contains('2.47'));
    expect(ids('', ContentLanguage.en), isEmpty);
  });
}
