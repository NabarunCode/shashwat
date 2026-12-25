// The page follows the word Listen reads (D100, Nabarun, 24 Dec 2026). On
// code 45 the words lit up, but when the meaning ran past the screen the
// page stayed where it was: the voice read on below the fold. D82's tests
// only asked if the word was marked, never if the reader could see it.
// These walk every word of long verses and measure where it is on screen.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/audio/word_times.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/verse_text.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/widgets/follow_spoken.dart';
import 'package:shashwat/widgets/scroll_fade.dart';
import 'package:shashwat/widgets/spoken_text.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

ListenController _listen() {
  final tmp = Directory.systemTemp.createTempSync('follow');
  addTearDown(() => tmp.deleteSync(recursive: true));
  final listen = ListenController(
    store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles(const []))),
    backend: FakeBackend(),
    chapterVerseIds: (_) => const [],
  );
  addTearDown(listen.dispose);
  return listen;
}

/// The meaning on the page in front.
Finder get _text => find.byType(SpokenText, skipOffstage: false).last;

/// The page's own up-and-down scroll.
ScrollPosition _scroll(WidgetTester t) => t
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(ScrollFade).last,
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          )
          .first,
    )
    .position;

Rect _window(WidgetTester t) => t.getRect(find.byType(ScrollFade).last);

/// Where [word] is on the screen now, or null when not in the text shown.
Rect? _wordRect(WidgetTester t, SpokenWord word) {
  final range = t.widget<SpokenText>(_text).debugRange(word);
  if (range == null) return null;
  final p = t.renderObject<RenderParagraph>(
    find.descendant(of: _text, matching: find.byType(RichText)).first,
  );
  final boxes = p.getBoxesForSelection(
    TextSelection(baseOffset: range.$1, extentOffset: range.$2),
  );
  var r = boxes.first.toRect();
  for (final b in boxes.skip(1)) {
    r = r.expandToInclude(b.toRect());
  }
  return r.shift(p.localToGlobal(Offset.zero));
}

/// Every word of the meaning shown, in the order Listen reads them.
List<SpokenWord> _words(WidgetTester t, String lang) {
  final text = t.widget<SpokenText>(_text);
  return [
    for (final p in text.pieces)
      for (final e in (p.plains ?? const <String, String>{}).entries)
        for (var i = 0; i < e.value.trim().split(RegExp(r'\s+')).length; i++)
          if (text.debugRange(SpokenWord(e.key, lang, i)) != null)
            SpokenWord(e.key, lang, i),
  ];
}

Future<void> _open(
  WidgetTester t,
  ListenController listen, {
  required String mode,
  required String lang,
  required String verse,
  Phone phone = Phone.normal,
  int textStep = 0,
}) async {
  await startApp(t, phone, {
    ...readerPrefs(mode: mode, lang: lang, dark: true, textStep: textStep),
    'last_verse': verse,
  }, listen: listen);
  if (mode == 'full') {
    await t.tap(find.byIcon(Icons.menu_book_outlined).last);
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.bookmark_outline));
    await t.pumpAndSettle();
    expect(find.byType(VerseScreen), findsOneWidget);
  }
}

final _times = jsonDecode(
  File(WordTimes.asset).readAsStringSync(),
) as Map<String, dynamic>;

/// How long the voice takes over [w], from the app's own word timings.
Duration _spokenFor(SpokenWord w) {
  final t = ((_times[w.lang] as Map)[w.verseId] as List).cast<int>();
  return Duration(milliseconds: (t[w.index + 2] - t[w.index + 1]) * 10);
}

/// Reads [words] at the voice's own pace and returns those not fully on
/// screen at the end of their time.
Future<List<String>> _read(
  WidgetTester t,
  ListenController listen,
  List<SpokenWord> words,
) async {
  final lost = <String>[];
  for (final w in words) {
    listen.spokenWord.value = w;
    for (var ms = _spokenFor(w).inMilliseconds; ms > 0; ms -= 32) {
      await t.pump(Duration(milliseconds: ms < 32 ? ms : 32));
    }
    final r = _wordRect(t, w)!;
    final win = _window(t);
    if (r.top < win.top || r.bottom > win.bottom) {
      lost.add('${w.verseId} word ${w.index}: $r outside $win');
    }
  }
  return lost;
}

void main() {
  setUpAll(loadAppFonts);

  for (final mode in ['simple', 'full']) {
    for (final lang in ['en', 'hi', 'bn']) {
      for (final (phone, step) in [
        (Phone.normal, 0),
        (Phone.normal, 3),
        (Phone.small, 3),
      ]) {
        testWidgets('$mode $lang ${phone.name} text step $step: every word '
            'read is on screen, 1.26 to 1.30', (t) async {
          final listen = _listen();
          await _open(
            t,
            listen,
            mode: mode,
            lang: lang,
            verse: '1.26',
            phone: phone,
            textStep: step,
          );
          final words = _words(t, lang);
          expect(words.length, greaterThan(50));
          final lost = await _read(t, listen, words);
          expect(
            lost,
            isEmpty,
            reason: '${lost.length} of ${words.length} words read off screen',
          );
          listen.spokenWord.value = null;
          await t.pumpAndSettle();
        });
      }
    }
  }

  // The longest single verses and groups, wherever they are.
  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('$lang: the five longest pages, both views', (t) async {
      int length(List<Verse> g) =>
          plainsOf(g, ContentLanguage.values.byName(lang)).values.join().length;
      final pages = groupPages(realLibrary, realLibrary.verses)
        ..sort((a, b) => length(b) - length(a));
      final timed = _times[lang] as Map;
      final longest = pages
          .where((g) => g.every((v) => timed.containsKey(v.id)))
          .take(5);
      for (final g in longest) {
        for (final mode in ['simple', 'full']) {
          final listen = _listen();
          await _open(t, listen, mode: mode, lang: lang, verse: g.first.id);
          final lost = await _read(t, listen, _words(t, lang));
          expect(lost, isEmpty, reason: '$mode ${g.first.id}');
          await t.pumpWidget(const SizedBox());
        }
      }
    });
  }

  group('the reader comes first', () {
    late ListenController listen;
    late List<SpokenWord> words;
    Future<void> open(WidgetTester t, {String verse = '1.26'}) async {
      listen = _listen();
      await _open(t, listen, mode: 'full', lang: 'en', verse: verse);
      words = _words(t, 'en');
    }

    Future<void> say(WidgetTester t, SpokenWord? w) async {
      listen.spokenWord.value = w;
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 500));
    }

    testWidgets('a meaning that fits the screen never moves', (t) async {
      await open(t, verse: '2.47');
      final short = words.where((w) {
        final r = _wordRect(t, w)!;
        return r.bottom < _window(t).bottom - r.height * 3;
      });
      expect(short, isNotEmpty);
      for (final w in short) {
        await say(t, w);
        expect(_scroll(t).pixels, 0);
      }
    });

    // Nabarun, 25 Dec 2026: "It jerks a lot." The first version moved the
    // page 316 dp in 0.45 s, 1,855 dp a second at its fastest.
    testWidgets('the page moves softly: about a line at a time, no jerk', (
      t,
    ) async {
      await open(t);
      final line = _wordRect(t, words.first)!.height;
      final at = <double>[];
      for (final w in words) {
        listen.spokenWord.value = w;
        for (var ms = _spokenFor(w).inMilliseconds; ms > 0; ms -= 16) {
          await t.pump(const Duration(milliseconds: 16));
          at.add(_scroll(t).pixels);
        }
      }
      expect(at.last, greaterThan(line * 2));
      var fastest = 0.0;
      var kick = 0.0;
      var still = 0;
      double? before;
      // Speed over 4 frames, and how much it changes from one to the next.
      for (var i = 4; i < at.length; i += 4) {
        final v = (at[i] - at[i - 4]) / 0.064;
        expect(v, greaterThanOrEqualTo(0), reason: 'moved back');
        if (v > fastest) fastest = v;
        final change = (v - (before ?? 0)).abs();
        if (change > kick) kick = change;
        if (v == 0) still++;
        before = v;
      }
      expect(fastest, lessThan(line * 3), reason: 'dp a second');
      expect(kick, lessThan(line), reason: 'sudden change of speed');
      // Most of the time the text rests.
      expect(still / (at.length / 4), greaterThan(0.6));
    });

    // Approved on video, 25 Dec 2026: "much better. Let's lock it." Change
    // these only with his OK and a new line in D100.
    test('the approved movement is locked', () {
      expect(FollowSpoken.lineMove, const Duration(milliseconds: 1400));
      expect(FollowSpoken.farMove, const Duration(milliseconds: 1400));
      expect(FollowSpoken.restAt, 0.55);
    });

    test('a move asked for during another carries on at its speed', () {
      final a = SoftMove(
        from: 0,
        to: 40,
        speed: 0,
        push: 0,
        seconds: 1.4,
        pixel: 0.001,
      )..x(0.7);
      expect(a.speedNow, greaterThan(40));
      final b = SoftMove(
        from: 20,
        to: 80,
        speed: a.speedNow,
        push: a.pushNow,
        seconds: 1.4,
        pixel: 0.001,
      );
      expect(b.dx(0), closeTo(a.speedNow, 0.001));
      var last = 20.0;
      for (var s = 0.0; s <= 1.4; s += 0.016) {
        expect(b.x(s), greaterThanOrEqualTo(last));
        last = b.x(s);
      }
      expect(b.x(1.4), 80);
      expect(b.dx(1.4), 0);
    });

    testWidgets('a button on the page works while the page moves', (t) async {
      await open(t);
      listen.spokenWord.value = words.last;
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      final p = _scroll(t);
      expect(p.isScrollingNotifier.value, isTrue);
      expect(
        (p as ScrollPositionWithSingleContext).activity!.shouldIgnorePointer,
        isFalse,
      );
      await t.pumpAndSettle();
    });

    testWidgets('nothing moves under a resting finger', (t) async {
      await open(t);
      final g = await t.startGesture(_window(t).center);
      await say(t, words.last);
      expect(_scroll(t).pixels, 0);
      await g.up();
      await say(t, words[words.length - 2]);
      expect(_scroll(t).pixels, greaterThan(0));
    });

    testWidgets('scrolled away by hand, the page stays there until the word '
        'is back on screen', (t) async {
      await open(t);
      // Far enough down to be off screen once back at the top.
      final deep = words[words.length - 12];
      await say(t, words[words.length ~/ 2]);
      await say(t, deep);
      final followed = _scroll(t).pixels;
      expect(followed, greaterThan(0));
      // Back up to the picture.
      await t.drag(find.byType(ScrollFade).last, Offset(0, followed + 40));
      await t.pumpAndSettle();
      expect(_scroll(t).pixels, 0);
      await t.pump(const Duration(seconds: 3));
      for (final w in words.skip(words.length - 10)) {
        await say(t, w);
        expect(_scroll(t).pixels, 0, reason: 'yanked back');
      }
      // The reader finds the word again: the page follows from there.
      await t.drag(find.byType(ScrollFade).last, Offset(0, -followed));
      await t.pumpAndSettle();
      await say(t, deep);
      await t.pump(const Duration(seconds: 3));
      await say(t, deep);
      await say(t, words.last);
      final r = _wordRect(t, words.last)!;
      expect(r.bottom, lessThan(_window(t).bottom));
    });

    testWidgets('a new meaning is followed again, from the Sanskrit and '
        'word meanings far below too', (t) async {
      await open(t, verse: '2.47');
      _scroll(t).jumpTo(_scroll(t).maxScrollExtent);
      await t.drag(find.byType(ScrollFade).last, const Offset(0, -60));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 3));
      await say(t, words.first);
      await say(t, words[1]);
      final r = _wordRect(t, words[1])!;
      expect(r.top, greaterThanOrEqualTo(_window(t).top));
      expect(r.bottom, lessThan(_window(t).bottom));
    });

    testWidgets('another translation on screen: nothing moves', (t) async {
      listen = _listen();
      await startApp(t, Phone.normal, {
        ...readerPrefs(mode: 'full', lang: 'en', dark: true),
        'last_verse': '1.26',
        'translation_mode': 'faithful',
      }, listen: listen);
      await t.tap(find.byIcon(Icons.menu_book_outlined).last);
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.bookmark_outline));
      await t.pumpAndSettle();
      expect(
        t
            .widget<SpokenText>(_text)
            .debugRange(const SpokenWord('1.30', 'en', 3)),
        isNull,
      );
      _scroll(t).jumpTo(100);
      await say(t, const SpokenWord('1.30', 'en', 3));
      expect(_scroll(t).pixels, 100);
    });

    testWidgets('Remove animations: straight there, no movement', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await open(t);
      listen.spokenWord.value = words.last;
      await t.pump();
      await t.pump();
      expect(_scroll(t).isScrollingNotifier.value, isFalse);
      expect(_wordRect(t, words.last)!.bottom, lessThan(_window(t).bottom));
    });

    testWidgets('a move only scrolls: the page is not rebuilt (D86)', (
      t,
    ) async {
      await open(t);
      listen.spokenWord.value = words.last;
      await t.pump();
      await t.pump();
      expect(_scroll(t).isScrollingNotifier.value, isTrue);
      final rebuilt = <String>[];
      debugOnRebuildDirtyWidget = (e, _) =>
          rebuilt.add('${e.widget.runtimeType}');
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      debugOnRebuildDirtyWidget = null;
      expect(_scroll(t).pixels, greaterThan(0));
      // Only the list building its next row as it comes into view, as for
      // any scroll by hand; never the page or the meaning.
      expect(rebuilt.toSet().intersection({'ListView', 'SpokenText'}), isEmpty);
      expect(rebuilt.length, lessThan(60));
      await t.pumpAndSettle();
    });
  });

  group('with Listen itself playing', () {
    late ListenController listen;

    /// 1.26 to 1.30 in Full view, playing, its meaning at the last word.
    Future<List<SpokenWord>> play(WidgetTester t) async {
      final tmp = Directory.systemTemp.createTempSync('follow-play');
      addTearDown(() => tmp.deleteSync(recursive: true));
      listen = ListenController(
        store: AudioStore(
          root: tmp,
          fetcher: FakeFetcher(
            serverFiles([
              for (final v in realLibrary.inChapter(1))
                for (final set in ['sa-spoken', 'en']) '$set/01/${v.id}.opus',
            ]),
          ),
        ),
        backend: FakeBackend(verseLength: const Duration(seconds: 60)),
        chapterVerseIds: (_) => const [],
      );
      addTearDown(listen.dispose);
      await _open(t, listen, mode: 'full', lang: 'en', verse: '1.26');
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('listen-button')).last);
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      for (var i = 0; i < 30 && listen.status != ListenStatus.playing; i++) {
        await t.pump(const Duration(milliseconds: 100));
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      expect(listen.status, ListenStatus.playing);
      await t.pump(const Duration(seconds: 1));
      return _words(t, 'en');
    }

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    void expectSeen(WidgetTester t, SpokenWord w) {
      final r = _wordRect(t, w)!;
      expect(r.top, greaterThanOrEqualTo(_window(t).top));
      expect(r.bottom, lessThanOrEqualTo(_window(t).bottom));
    }

    testWidgets('resuming after a scroll by hand goes back to the word', (
      t,
    ) async {
      final words = await play(t);
      listen.spokenWord.value = words.last;
      await settle(t);
      expectSeen(t, words.last);
      await t.runAsync(listen.pause);
      await t.drag(find.byType(ScrollFade).last, const Offset(0, 2000));
      await settle(t);
      await t.pump(const Duration(seconds: 3));
      await settle(t);
      expect(_scroll(t).pixels, 0, reason: 'moved while paused');
      await t.runAsync(listen.resume);
      await settle(t);
      expectSeen(t, words.last);
      await t.runAsync(listen.stop);
    });

    testWidgets('read on with the screen off: the word is there on coming '
        'back', (t) async {
      final words = await play(t);
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      for (final w in words) {
        listen.spokenWord.value = w;
      }
      for (final s in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await settle(t);
      expectSeen(t, words.last);
      await t.runAsync(listen.stop);
    });

    testWidgets('the next page starts at its top and is followed too', (
      t,
    ) async {
      final words = await play(t);
      listen.spokenWord.value = words.last;
      await settle(t);
      expect(_scroll(t).pixels, greaterThan(0));
      final key = listen.activeKey;
      for (var i = 0; i < 6 && listen.activeKey == key; i++) {
        await t.runAsync(() async {
          unawaited(listen.skip(1));
          await Future<void>.delayed(const Duration(milliseconds: 300));
        });
        await settle(t);
      }
      expect(listen.activeKey, isNot(key));
      expect(_scroll(t).pixels, 0);
      final next = _words(t, 'en');
      expect(next, isNotEmpty);
      listen.spokenWord.value = next.last;
      await settle(t);
      expectSeen(t, next.last);
      await t.runAsync(listen.stop);
    });
  });
}
