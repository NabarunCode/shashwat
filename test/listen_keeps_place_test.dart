// D102 (24 Dec 2026): Listen never leaves the reader behind. Judged by what
// is heard and shown: which verses sounded, which page is on screen, what
// was marked read.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/screens/settings_screen.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/listen_button.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

/// Knows which verses sounded, and whether the phone was told to hold.
class _Voice extends FakeBackend {
  _Voice(Duration length) : super(verseLength: length);
  bool held = false;

  /// Verses started while nothing held the sound.
  final heard = <String>[];

  @override
  Future<void> play(List<QueueItem> items, void Function(int) onItem) {
    if (!held && !heard.contains(items.first.verseId)) {
      heard.add(items.first.verseId);
    }
    return super.play(items, onItem);
  }

  @override
  Future<void> stop() async => held = false;
  @override
  Future<void> pause() async => held = true;
  @override
  Future<void> resume() async => held = false;
}

void main() {
  setUpAll(loadAppFonts);

  late ListenController listen;
  late _Voice voice;
  late FakeFetcher server;
  late AppState state;

  Future<void> tick(WidgetTester t, [int n = 10]) async {
    for (var i = 0; i < n; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> start(
    WidgetTester t,
    String mode, {
    Duration verse = const Duration(seconds: 2),
    Duration wait = const Duration(minutes: 1),
    String at = '2.47',
    bool daily = false,
  }) async {
    final tmp = Directory.systemTemp.createTempSync('keeps-place');
    addTearDown(() => tmp.deleteSync(recursive: true));
    server = FakeFetcher(
      serverFiles([
        for (final v in realLibrary.verses) ...[
          verseFile('sa-spoken', v.id),
          verseFile('en', v.id),
        ],
      ]),
    );
    listen = ListenController(
      store: AudioStore(root: tmp, fetcher: server),
      backend: voice = _Voice(verse),
      chapterVerseIds: (_) => const [],
      waitForNetwork: wait,
      retryEvery: const Duration(milliseconds: 500),
    );
    state = await startApp(t, Phone.normal, {
      ...readerPrefs(mode: mode, lang: 'en', dark: false),
      // Another day, so Simple opens on today's verse (D76).
      if (daily) 'simple_day': '2026-12-12',
    }, listen: listen);
    if (mode == 'full' && !daily) {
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
    for (var i = 0; i < 40 && !listen.playingOn; i++) {
      await tick(t, 1);
    }
    expect(listen.playingOn, isTrue);
    await t.pump();
  }

  Future<void> end(WidgetTester t) async {
    await t.runAsync(listen.stop);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 2));
  }

  /// The page on screen, by its Listen button.
  String shown(WidgetTester t) =>
      t.widgetList<ListenButton>(find.byType(ListenButton)).last.group.first.id;

  for (final mode in ['simple', 'full']) {
    for (final timer in [false, true]) {
      testWidgets('$mode: connection lost midway, timer $timer: waits on the '
          'next verse, then reads it', (t) async {
        await start(t, mode);
        if (timer) listen.setTimer(const Duration(minutes: 30));
        server.offline = true;
        await tick(t, 100);
        expect(voice.heard, ['2.47']);
        expect(shown(t), '2.48');
        expect(state.readVerses, isNot(contains('2.49')));
        server.offline = false;
        await tick(t, 20);
        expect(voice.heard, ['2.47', '2.48']);
        expect(shown(t), '2.48');
        await end(t);
      });
    }

    testWidgets('$mode: a connection that stays away ends Listen on its verse '
        'and says why', (t) async {
      await start(t, mode, wait: const Duration(milliseconds: 600));
      listen.setTimer(const Duration(minutes: 30));
      server.offline = true;
      for (var i = 0; i < 200 && listen.status != ListenStatus.idle; i++) {
        await tick(t, 1);
      }
      expect(listen.status, ListenStatus.idle);
      await t.pump(const Duration(milliseconds: 400));
      expect(voice.heard, ['2.47']);
      expect(shown(t), '2.48');
      expect(find.textContaining('Connect once'), findsOneWidget);
      await end(t);
    });

    testWidgets('$mode: a swipe while paused stays silent until Resume', (
      t,
    ) async {
      await start(t, mode, verse: const Duration(seconds: 60));
      await t.tap(find.byKey(const ValueKey('listen-pause')).last);
      await tick(t, 2);
      await t.flingFrom(const Offset(300, 350), const Offset(-220, 0), 1200);
      await tick(t, 20);
      expect(shown(t), '2.48');
      expect(listen.paused, isTrue);
      expect(voice.held, isTrue);
      expect(voice.heard, ['2.47']);
      await t.tap(find.byKey(const ValueKey('listen-pause')).last);
      await tick(t, 5);
      expect(listen.paused, isFalse);
      expect(voice.heard, ['2.47', '2.48']);
      await end(t);
    });
  }

  // The daily verse plays on by a 5 minute timer (D101); Full's daily list
  // has no end, so a lost connection there used to be able to flip on until
  // the time was up.
  for (final mode in ['simple', 'full']) {
    testWidgets('$mode Daily verse: a lost connection waits on the next '
        'verse, and only the timer or a minute ends it', (t) async {
      await start(t, mode, daily: true);
      expect(listen.timerChoice, 5);
      // The next verses may be on the phone already: those still play.
      server.offline = true;
      await tick(t, 150);
      final waiting = shown(t);
      final heard = [...voice.heard];
      expect(heard, isNot(contains(waiting)));
      await tick(t, 80);
      expect(shown(t), waiting);
      expect(voice.heard, heard);
      server.offline = false;
      // Usually 10 ticks; a busy test machine can need more than 15.
      for (var i = 0; i < 100 && !voice.heard.contains(waiting); i++) {
        await tick(t, 1);
      }
      expect(voice.heard, [...heard, waiting]);
      await end(t);
    });
  }

  testWidgets('"Listen continuously" switched off while it plays: ends after '
      'the verse playing', (t) async {
    await start(t, 'simple', verse: const Duration(seconds: 8));
    unawaited(
      Navigator.of(
        t.element(find.byType(ListenButton).last),
      ).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
    );
    await tick(t, 6);
    final row = find.byKey(const ValueKey('listen-continuously'));
    for (var i = 0; i < 20 && row.evaluate().isEmpty; i++) {
      await t.dragFrom(const Offset(200, 600), const Offset(0, -200));
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.ensureVisible(row);
    await t.pump();
    await t.tap(find.descendant(of: row, matching: find.byType(Switch)));
    await t.pump();
    expect(state.listenContinuously, isFalse);
    expect(listen.playingOn, isFalse);
    expect(listen.status, ListenStatus.playing);
    await tick(t, 150);
    expect(voice.heard, ['2.47']);
    expect(listen.status, ListenStatus.idle);
    await end(t);
  });

  testWidgets('a passage opened over a verse being read stops Listen', (
    t,
  ) async {
    await start(t, 'full', verse: const Duration(seconds: 60), at: '6.40');
    final verse = realLibrary.byId('6.40')!;
    unawaited(
      Navigator.of(t.element(find.byType(ListenButton).last)).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              VerseScreen(initial: verse, within: realLibrary.passageOf(verse)),
        ),
      ),
    );
    await tick(t, 10);
    expect(listen.status, ListenStatus.idle);
    await end(t);
  });

  test('a verse the server lacks is still passed over', () async {
    final tmp = Directory.systemTemp.createTempSync('keeps-place');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final pages = [
      for (final id in ['2.47', '2.48', '2.49']) [realLibrary.byId(id)!],
    ];
    final files = serverFiles([
      for (final p in pages) ...[
        verseFile('sa-spoken', p.first.id),
        verseFile('en', p.first.id),
      ],
    ]);
    files.remove(verseFile('sa-spoken', '2.48'));
    files.remove(verseFile('en', '2.48'));
    final voice = _Voice(const Duration(milliseconds: 20));
    final listen = ListenController(
      store: AudioStore(root: tmp, fetcher: _Lacks(files)),
      backend: voice,
      chapterVerseIds: (_) => const [],
    );
    List<Verse>? turn(List<Verse> from, int by, {bool look = false}) {
      final at = pages.indexWhere((p) => p.first.id == from.first.id) + by;
      return at < 0 || at >= pages.length ? null : pages[at];
    }

    await listen.toggle(
      pages.first,
      lang: ContentLanguage.en,
      settings: _Quiet(),
      turn: turn,
      playOn: const PlayOn(),
    );
    expect(voice.heard, ['2.47', '2.49']);
  });
}

/// Answers 404 for what it lacks, as the live server does.
class _Lacks extends FakeFetcher {
  _Lacks(super.files);
  @override
  Future<List<int>> get(String path, {void Function(int)? onBytes}) async =>
      files[path] ?? (throw AudioFetchError('404', notFound: true));
}

class _Quiet implements ListenSettings {
  @override
  SanskritVoice sanskritVoice = SanskritVoice.spoken;
  @override
  bool bedOn = false;
  @override
  double bedVolume = 1;
}
