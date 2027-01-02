// D123 (2 Jan 2027): the whole-screen picture while Listen plays. Judged by
// what the reader sees over time: when it comes, what a touch does, and that
// every word being read stays on the screen.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/audio/word_times.dart';
import 'package:shashwat/data/card_images.dart';
import 'package:shashwat/data/mural_images.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/listen_button.dart';
import 'package:shashwat/widgets/living_listen.dart';
import 'package:shashwat/widgets/living_picture.dart';
import 'package:shashwat/widgets/picture_card.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

/// Plays until the test says the verse is over, and says where it is.
class Voice extends FakeBackend implements AudioPositions {
  final _at = StreamController<Duration>.broadcast(sync: true);
  late void Function(int) _item;
  Completer<void>? _playing;

  @override
  Stream<Duration> get positions => _at.stream;
  void at(Duration d) => _at.add(d);

  /// The item playing: 0 the Sanskrit, 2 the meaning.
  void item(int i) => _item(i);
  void over() => _playing?.complete();

  @override
  Future<void> play(List<QueueItem> items, void Function(int) onItem) {
    _item = onItem;
    onItem(0);
    return (_playing = Completer<void>()).future;
  }

  @override
  Future<void> stop() async {
    if (!(_playing?.isCompleted ?? true)) _playing!.complete();
  }
}

/// Every word 0.3 s, for every verse: what the tests need of word_times.json.
WordTimes evenTimes() => WordTimes.parse(
  jsonEncode({
    for (final l in ['en', 'hi', 'bn'])
      l: {
        for (final v in realLibrary.verses)
          v.id: [
            utf8.encode('audio of ${verseFile(l, v.id)}').length,
            for (
              var i = 0;
              i <=
                  v.translations[l]!['plain']!
                      .trim()
                      .split(RegExp(r'\s+'))
                      .length;
              i++
            )
              i * 30,
          ],
      },
  }),
);

late ListenController listen;
late Voice voice;
late AppState state;
final _times = evenTimes();

final living = find.byKey(const ValueKey('living-listen'));

/// Lets real work (files, pictures) finish, then shows a frame.
Future<void> settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await t.pump(const Duration(milliseconds: 1));
  }
}

/// [seconds] pass on the phone, in steps, as they would.
Future<void> pass(WidgetTester t, double seconds) async {
  for (var left = (seconds * 1000).round(); left > 0; left -= 100) {
    await t.pump(Duration(milliseconds: left < 100 ? left : 100));
  }
  await settle(t, 4);
}

/// The whole screen is there, however long this computer took to read the
/// picture (real time, unlike the test's clock).
Future<void> opened(WidgetTester t) async {
  for (var i = 0; i < 40 && living.evaluate().isEmpty; i++) {
    await settle(t);
  }
  expect(living, findsOneWidget);
}

Future<void> startListening(
  WidgetTester t, {
  String screen = 'simple',
  Phone phone = Phone.normal,
  String lang = 'en',
  String at = '2.47',
  int textStep = 0,
  bool dark = true,
  double pixelRatio = 1,
  Map<String, Object> prefs = const {},
}) async {
  final tmp = Directory.systemTemp.createTempSync('living');
  addTearDown(() => tmp.deleteSync(recursive: true));
  LivingView.still = false;
  listen = ListenController(
    store: AudioStore(
      root: tmp,
      fetcher: FakeFetcher(
        serverFiles([
          for (final v in realLibrary.verses) ...[
            verseFile('sa-spoken', v.id),
            verseFile(lang, v.id),
          ],
        ]),
      ),
    ),
    backend: voice = Voice(),
    wordTimes: _times,
    chapterVerseIds: (_) => const [],
  );
  state = await startApp(
    t,
    phone,
    {
      ...readerPrefs(
        mode: screen == 'simple' ? 'simple' : 'full',
        lang: lang,
        dark: dark,
        textStep: textStep,
      ),
      'last_verse': at,
      'living_listen': true,
      ...prefs,
    },
    listen: listen,
    pixelRatio: pixelRatio,
  );
  if (screen == 'verse') {
    unawaited(
      Navigator.of(t.element(find.byType(Scaffold).first)).push(
        MaterialPageRoute<void>(
          builder: (_) => VerseScreen(initial: realLibrary.byId(at)!),
        ),
      ),
    );
    await t.pumpAndSettle();
  }
  await t.tap(find.byKey(const ValueKey('listen-button')).last);
  for (var i = 0; i < 60 && listen.status != ListenStatus.playing; i++) {
    await settle(t, 1);
  }
  expect(listen.status, ListenStatus.playing);
}

Future<void> finish(WidgetTester t) async {
  await t.runAsync(listen.stop);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 11));
}

/// The page on the verse screen, by its Listen button.
String shown(WidgetTester t) =>
    t.widgetList<ListenButton>(find.byType(ListenButton)).last.group.first.id;

void main() {
  setUpAll(() async {
    await loadAppFonts();
    // Read outside a test's own clock, which would hold it back later.
    await LivingDepth.of('2.47.webp');
  });

  for (final screen in ['simple', 'verse', 'daily']) {
    testWidgets('$screen: opens after 3 s, a touch brings the buttons back, '
        'and it returns 5 s after the last touch', (t) async {
      await startListening(t, screen: screen);
      await pass(t, 2.6);
      expect(living, findsNothing);
      await pass(t, 2);
      await opened(t);

      await t.tapAt(const Offset(200, 300));
      await pass(t, 0.6);
      expect(living, findsNothing);
      expect(listen.paused, isFalse);
      // Reading on the page: each touch starts the 5 seconds again.
      await pass(t, 3.4);
      await t.dragFrom(const Offset(200, 420), const Offset(0, -60));
      await pass(t, 4);
      expect(living, findsNothing);
      await pass(t, 2.5);
      await opened(t);
      await finish(t);
    });

    testWidgets('$screen: the phone\'s clock stays readable, on the picture '
        'and after it', (t) async {
      for (final dark in [true, false]) {
        await startListening(t, screen: screen, dark: dark);
        Brightness? clock() =>
            SystemChrome.latestStyle?.statusBarIconBrightness;
        final page = dark ? Brightness.light : Brightness.dark;
        expect(clock(), page);
        await pass(t, 4.5);
        await opened(t);
        await pass(t, 1.5); // faded in
        expect(clock(), Brightness.dark); // 2.47 is light at the top
        await t.tapAt(const Offset(200, 300));
        await pass(t, 1);
        expect(living, findsNothing);
        expect(clock(), page);
        await finish(t);
      }
    });

    testWidgets('$screen: Pause keeps the normal screen, Resume brings the '
        'picture back, and the end closes it', (t) async {
      await startListening(t, screen: screen);
      await pass(t, 4.5);
      await t.tapAt(const Offset(200, 300));
      await pass(t, 0.6);
      await t.tap(find.byKey(const ValueKey('listen-pause')).last);
      await pass(t, 20);
      expect(listen.paused, isTrue);
      expect(living, findsNothing);
      await t.tap(find.byKey(const ValueKey('listen-pause')).last);
      await pass(t, 2);
      expect(living, findsNothing);
      await pass(t, 5);
      await opened(t);
      // Paused from the lock screen or by a call: the buttons show again.
      await listen.pause();
      await pass(t, 0.6);
      expect(living, findsNothing);
      await listen.resume();
      await pass(t, 5);
      await opened(t);
      listen.setTimer(const Duration(minutes: 5));
      listen.debugTimeUp();
      voice.over();
      await settle(t);
      await pass(t, 3);
      expect(listen.status, ListenStatus.idle);
      expect(living, findsNothing);
      await finish(t);
    });

    testWidgets('$screen: the next verse comes in on the whole screen, named, '
        'and the page under it has turned too', (t) async {
      await startListening(t, screen: screen);
      await pass(t, 4.5);
      final first = shown(t);
      voice.over();
      await settle(t);
      await pass(t, 1);
      await opened(t);
      final next = listen.page!.first.id;
      expect(next, isNot(first));
      expect(find.byKey(ValueKey('living-$next')), findsOneWidget);
      expect(find.byKey(ValueKey('living-$first')), findsNothing);
      final pill = find.descendant(
        of: find.byKey(const ValueKey('living-pill')),
        matching: find.text('Verse $next'),
      );
      expect(pill, findsOneWidget);
      double opacity() => t
          .widget<AnimatedOpacity>(
            find.ancestor(of: pill, matching: find.byType(AnimatedOpacity)),
          )
          .opacity;
      expect(opacity(), 1);
      await pass(t, 3.5);
      expect(opacity(), 0);
      await t.tapAt(const Offset(200, 300));
      await pass(t, 0.8);
      expect(shown(t), next);
      await finish(t);
    });
  }

  testWidgets('switched off in Settings it never opens', (t) async {
    await startListening(t, prefs: {'living_listen': false});
    await pass(t, 15);
    expect(living, findsNothing);
    await finish(t);
  });

  testWidgets("the phone's Back closes it and stays in the app", (t) async {
    await startListening(t);
    await pass(t, 4.5);
    await opened(t);
    await t.binding.handlePopRoute();
    await pass(t, 0.6);
    expect(living, findsNothing);
    expect(find.byType(ListenButton), findsWidgets);
    expect(listen.paused, isFalse);
    await finish(t);
  });

  testWidgets('waits while the sleep timer sheet is open', (t) async {
    await startListening(t);
    await t.tap(find.byKey(const ValueKey('sleep-timer')).last);
    await pass(t, 12);
    expect(living, findsNothing);
    await t.tap(find.byKey(const ValueKey('stop-15')));
    await pass(t, 4);
    expect(living, findsNothing);
    await pass(t, 3);
    await opened(t);
    await finish(t);
  });

  testWidgets('with a screen reader the buttons stay', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await startListening(t);
    await pass(t, 15);
    expect(living, findsNothing);
    await finish(t);
  });

  testWidgets('with Remove animations it opens at once and stands still', (
    t,
  ) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await startListening(t);
    await pass(t, 4);
    await opened(t);
    expect(t.binding.transientCallbackCount, 0);
    voice.over();
    await settle(t);
    await pass(t, 0.2);
    await opened(t);
    expect(find.byType(CustomPaint), findsWidgets);
    await finish(t);
  });

  testWidgets('the screen stays on while it shows, for 10 minutes at most, '
      'and not with a sleep timer', (t) async {
    final asked = <bool>[];
    const channel = MethodChannel('in.shashwat.gita/device');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      c,
    ) async {
      if (c.method == 'keepScreenOn') asked.add(c.arguments as bool);
      return null;
    });
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await startListening(t);
    await pass(t, 4.5);
    expect(asked, [true]);
    await t.pump(const Duration(minutes: 10));
    expect(asked, [true, false]);
    await t.tapAt(const Offset(200, 300));
    await pass(t, 0.6);
    asked.clear();
    listen.setTimer(const Duration(minutes: 30));
    await pass(t, 7);
    await opened(t);
    expect(asked, isNot(contains(true)));
    await finish(t);
  });

  // The verse screen under it is not drawn, and a moving picture rebuilds
  // nothing (D86).
  testWidgets('costs: no rebuilds while the picture moves, and the verse '
      'screen under it is not drawn', (t) async {
    await startListening(t);
    await pass(t, 4);
    await pass(t, 2);
    await opened(t);
    var built = 0;
    debugOnRebuildDirtyWidget = (_, _) => built++;
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    debugOnRebuildDirtyWidget = null;
    expect(built, 0);
    // Nothing of the verse screen is drawn: the covering box paints no child.
    final cover = t.renderObject(
      find.byWidgetPredicate((w) => '${w.runtimeType}' == '_Cover').last,
    );
    expect(cover, paintsNothing);
    await t.tapAt(const Offset(200, 300));
    await t.pump(const Duration(milliseconds: 50));
    expect(cover, isNot(paintsNothing));
    await finish(t);
  });

  // Long verses, big text, small and wide screens: the word being read is
  // always inside its room, and nothing overflows.
  String longest(String lang) {
    String? id;
    var most = 0;
    for (final v in realLibrary.verses) {
      final n = v.translations[lang]!['plain']!.length;
      if (n > most) (most, id) = (n, v.id);
    }
    return id!;
  }

  for (final (phone, step, lang) in [
    (Phone.small, 3, 'bn'),
    (Phone.small, 3, 'en'),
    (Phone.tiny, 0, 'hi'),
    (Phone.normal, 0, 'bn'),
    (Phone.large, 3, 'hi'),
    (Phone.tablet10, 0, 'en'),
    (Phone.wide10, 3, 'bn'),
  ]) {
    testWidgets('${phone.name} step $step $lang: every word read is on '
        'screen', (t) async {
      final id = longest(lang);
      await startListening(
        t,
        phone: phone,
        lang: lang,
        textStep: step,
        at: id,
        prefs: {'path': 'full', 'wisdom_only': false},
      );
      await pass(t, 4.5);
      await opened(t);
      // In a group, its longest verse may not be the first: read to it.
      for (var i = 0; i < 9 && listen.currentVerseId != id; i++) {
        voice.over();
        await settle(t);
      }
      expect(listen.currentVerseId, id);
      voice.item(2);
      await pass(t, 1);
      final words = realLibrary
          .byId(id)!
          .translations[lang]!['plain']!
          .trim()
          .split(RegExp(r'\s+'))
          .length;
      final text = find.descendant(
        of: find.byKey(ValueKey('living-meaning-$id')),
        matching: find.byType(SingleChildScrollView),
      );
      final room = t.getRect(text);
      expect(room.height, greaterThan(60));
      for (var w = 0; w < words; w++) {
        voice.at(Duration(milliseconds: w * 300 + 50));
        // Shown as the voice goes: 0.3 s a word.
        for (var f = 0; f < 3; f++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final box = t.renderObject<RenderBox>(
          find.descendant(of: text, matching: find.byType(CustomPaint)).last,
        );
        final painter = (t.widget(
          find.descendant(of: text, matching: find.byType(CustomPaint)).last,
        ) as CustomPaint).painter!;
        Rect? lit;
        final probe = _Probe((r) => lit = r);
        painter.paint(probe, box.size);
        expect(lit, isNotNull);
        final y = box.localToGlobal(lit!.topLeft).dy;
        expect(
          y + lit!.height * 0.3 >= room.top &&
              y + lit!.height * 0.7 <= room.bottom,
          isTrue,
          reason: 'word $w at $y, room $room',
        );
      }
      await finish(t);
    });
  }

  test('every picture has its depth, and every cut-out its two files', () {
    final json = jsonDecode(
      File('assets/living/living.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final names = {...cardImageIds, ...muralForVerse.values};
    expect(json.keys.toSet(), containsAll(names));
    for (final e in json.entries) {
      final j = e.value as Map<String, dynamic>;
      expect(
        (j['g'] as String).length,
        (LivingDepth.cols + 1) * (LivingDepth.rows + 1),
      );
      if (j['b'] == null) continue;
      for (final part in ['bg', 'fg']) {
        expect(File('assets/living/${e.key}.$part.webp').existsSync(), isTrue);
      }
    }
    for (final v in realLibrary.verses) {
      expect(PictureCard.assetFor(v.id), isNotNull, reason: v.id);
    }
  });
}

/// Catches the lit word's box as it is painted.
class _Probe implements Canvas {
  _Probe(this.onBox);
  final void Function(Rect) onBox;
  @override
  void drawRRect(RRect r, Paint p) => onBox(r.outerRect);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}
