// D93 (23 Dec 2026): "Listen continuously". Listen plays on page after
// page, the screen turning with it, until the chapter or the list ends or
// the sleep timer runs out. The tanpura runs through, then fades.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/models.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles, verse;
import 'review_fixes_test.dart' show Settings;

/// Counts the background track's starts, stops and volume steps.
class BedBackend extends FakeBackend {
  BedBackend() : super(verseLength: const Duration(milliseconds: 20));
  int bedStarts = 0;
  int bedStops = 0;
  final volumes = <double>[];
  @override
  Future<void> startBed(File file, double volume) async {
    bedStarts++;
    await super.startBed(file, volume);
  }

  @override
  Future<void> stopBed() async => bedStops++;
  @override
  Future<void> setBedVolume(double volume) async => volumes.add(volume);
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('playon'));
  tearDown(() => tmp.deleteSync(recursive: true));

  final ids = ['2.70', '2.71', '2.72', '3.1', '3.2'];
  final pages = [
    for (final id in ids) [verse(id)],
  ];

  late FakeFetcher lastFetcher;

  ({ListenController listen, BedBackend backend, List<int> turned})
  setUpListen({Set<String> slow = const {}, int wait = 60}) {
    final backend = BedBackend();
    final listen = ListenController(
      store: AudioStore(
        root: tmp,
        fetcher: lastFetcher = _SlowFor(
          slow,
          serverFiles([
            for (final id in ids) ...[
              verseFile('sa-spoken', id),
              verseFile('en', id),
            ],
          ], bed: 'bed/tanpura.opus'),
          wait: wait,
        ),
      ),
      backend: backend,
      chapterVerseIds: (ch) => [
        for (final id in ids)
          if (id.startsWith('$ch.')) id,
      ],
    );
    return (listen: listen, backend: backend, turned: <int>[]);
  }

  /// The screen's pager: turns to the page and tells Listen, as screens do.
  ListenTurn turnFor(ListenController listen, List<int> turned) {
    var page = 0;
    return (from, by, {look = false}) {
      final at = pages.indexWhere((p) => p.first.id == from.first.id) + by;
      if (at < 0 || at >= pages.length) return null;
      if (!look) {
        page = at;
        turned.add(page);
        unawaited(listen.leave(pages[at]));
      }
      return pages[at];
    };
  }

  List<String> heardVerses(BedBackend b) =>
      {for (final i in b.played ?? const <QueueItem>[]) i.verseId}.toList();

  Future<void> idle(ListenController l) async {
    for (var i = 0; i < 400 && l.status != ListenStatus.idle; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  // Seen on GitHub's slow machines: the tanpura still downloading when the
  // next page began, so it started twice.
  test('a slow tanpura starts once for the whole session', () async {
    final (:listen, :backend, :turned) = setUpListen(
      slow: {'bed/tanpura.opus'},
    );
    await listen.toggle(
      pages.first,
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = true,
      turn: turnFor(listen, turned),
      playOn: const PlayOn(),
    );
    await idle(listen);
    expect(turned, [1, 2]);
    expect(backend.bedStarts, lessThanOrEqualTo(1));
  });

  // Release check, 23 Dec: "Listen to this chapter" must sound as soon as
  // the first verse is here, never after the whole chapter.
  test('Listen to this chapter plays the first verse first', () async {
    final rest = {
      for (final id in ids.skip(1)) ...[
        verseFile('sa-spoken', id),
        verseFile('en', id),
      ],
    };
    final (:listen, :backend, :turned) = setUpListen(slow: rest, wait: 3000);
    final fetcher = lastFetcher;
    final sw = Stopwatch()..start();
    final session = listen.toggle(
      pages.first,
      lang: ContentLanguage.en,
      settings: Settings(),
      turn: turnFor(listen, turned),
      playOn: const PlayOn(wholeChapter: true),
    );
    while (listen.status != ListenStatus.playing && sw.elapsed.inSeconds < 5) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(listen.status, ListenStatus.playing);
    expect(sw.elapsedMilliseconds, lessThan(1000));
    expect(fetcher.asked.where((p) => p.endsWith('.opus')).take(2), [
      verseFile('sa-spoken', '2.70'),
      verseFile('en', '2.70'),
    ]);
    await listen.stop();
    await session;
  });

  test('plays on page after page and stops where the chapter ends', () async {
    final (:listen, :backend, :turned) = setUpListen();
    final heard = <String>[];
    await listen.toggle(
      pages.first,
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = true,
      turn: turnFor(listen, turned),
      playOn: const PlayOn(),
      onListened: (g) => heard.addAll(g.map((v) => v.id)),
    );
    await idle(listen);
    expect(heardVerses(backend), ['2.70', '2.71', '2.72']);
    expect(heard, ['2.70', '2.71', '2.72']);
    // The screen turned with the voice, and not into chapter 3.
    expect(turned, [1, 2]);
    // One tanpura for the whole session, faded, then stopped.
    expect(backend.bedStarts, 1);
    expect(backend.volumes.take(3), [for (var i = 11; i >= 9; i--) i / 12]);
    expect(backend.bedStops, greaterThanOrEqualTo(1));
  });

  // D101 (his call, 24 Dec): the daily verse plays on for 5 minutes, into
  // whatever Next shows, also another chapter; the tanpura carries on
  // while the next verse is still downloading.
  test('daily verse: plays on into the next chapter on a timer, one tanpura '
      'through a slow download', () async {
    final (:listen, :backend, :turned) = setUpListen(
      slow: {verseFile('sa-spoken', '3.1'), verseFile('en', '3.1')},
      wait: 400,
    );
    final waits = <int>[];
    listen.addListener(() {
      // While 3.1 downloads, the session is still on and nothing stopped
      // the tanpura.
      if (listen.activeKey == '3.1' && listen.status == ListenStatus.loading) {
        waits.add(backend.bedStops);
      }
    });
    await listen.toggle(
      pages.first,
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = true,
      turn: turnFor(listen, turned),
      playOn: const PlayOn(
        chapterStops: false,
        timer: ListenController.dailyTimer,
      ),
    );
    expect(listen.timerOnly, isFalse); // the session has ended
    await idle(listen);
    expect(heardVerses(backend), ids);
    expect(turned, [1, 2, 3, 4]);
    expect(backend.bedStarts, 1);
    // Stopped once, at the very end, never between verses.
    expect(backend.bedStops, 1);
    expect(waits, isNotEmpty);
    expect(waits.every((n) => n == 0), isTrue);
  });

  test('daily verse: the timer runs from the first tap, 5 minutes', () async {
    final (:listen, backend: _, :turned) = setUpListen(
      slow: {verseFile('sa-spoken', '2.70')},
      wait: 300,
    );
    final session = listen.toggle(
      pages.first,
      lang: ContentLanguage.en,
      settings: Settings(),
      turn: turnFor(listen, turned),
      playOn: const PlayOn(
        chapterStops: false,
        timer: ListenController.dailyTimer,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(listen.timerOnly, isTrue);
    expect(listen.timerChoice, 5);
    expect(listen.timerLeft, ListenController.dailyTimer);
    await listen.stop();
    await session;
  });

  test('with the switch off, Listen plays its one page only', () async {
    final (:listen, :backend, :turned) = setUpListen();
    await listen.toggle(
      pages.first,
      lang: ContentLanguage.en,
      settings: Settings(),
      turn: turnFor(listen, turned),
    );
    await idle(listen);
    expect(heardVerses(backend), ['2.70']);
    expect(turned, isEmpty);
  });

  test('a running sleep timer carries on into the next chapter', () async {
    final (:listen, :backend, :turned) = setUpListen();
    unawaited(
      listen.toggle(
        pages.first,
        lang: ContentLanguage.en,
        settings: Settings(),
        turn: turnFor(listen, turned),
        playOn: const PlayOn(),
      ),
    );
    // The moon shows only while it plays.
    while (!listen.playingOn) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    listen.setTimer(const Duration(minutes: 15));
    await idle(listen);
    // On past 2.72 into chapter 3, to the end of the list.
    expect(heardVerses(backend), ids);
    expect(listen.timerLeft, isNull);
  });

  test('the timer running out stops after the verse playing', () async {
    final (:listen, :backend, :turned) = setUpListen();
    unawaited(
      listen.toggle(
        pages.first,
        lang: ContentLanguage.en,
        settings: Settings(),
        turn: turnFor(listen, turned),
        playOn: const PlayOn(),
      ),
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    listen.setTimer(Duration.zero);
    await idle(listen);
    expect(heardVerses(backend), ['2.70']);
  });

  test('a list stops at its own end, across chapters', () async {
    final (:listen, :backend, :turned) = setUpListen();
    await listen.toggle(
      pages.first,
      lang: ContentLanguage.en,
      settings: Settings(),
      turn: turnFor(listen, turned),
      playOn: PlayOn(
        chapterStops: false,
        listEnd: (next) => next.first.id == '3.2',
      ),
    );
    await idle(listen);
    expect(heardVerses(backend), ['2.70', '2.71', '2.72', '3.1']);
  });

  test('time left and the session bar while it plays on', () async {
    final (:listen, :backend, :turned) = setUpListen();
    unawaited(
      listen.toggle(
        pages.first,
        lang: ContentLanguage.en,
        settings: Settings(),
        turn: turnFor(listen, turned),
        playOn: const PlayOn(),
      ),
    );
    while (!listen.playingOn) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    expect(listen.minutesLeft, greaterThanOrEqualTo(1));
    expect(listen.sessionProgress, inInclusiveRange(0, 1));
    listen.setTimer(const Duration(minutes: 30));
    expect(listen.minutesLeft, 30);
    expect(listen.timerChoice, 30);
    expect(listen.sessionProgress, 0);
    await listen.stop();
    expect(listen.playingOn, isFalse);
    expect(listen.minutesLeft, isNull);
  });

  test('a tap while the next page is coming pauses, it never stops', () async {
    // 2.71 downloads slowly, so the next page is surely still coming.
    final (:listen, :backend, :turned) = setUpListen(
      slow: {verseFile('sa-spoken', '2.71'), verseFile('en', '2.71')},
    );
    unawaited(
      listen.toggle(
        pages.first,
        lang: ContentLanguage.en,
        settings: Settings(),
        turn: turnFor(listen, turned),
        playOn: const PlayOn(),
      ),
    );
    for (
      var i = 0;
      i < 2000 &&
          (listen.activeKey != '2.71' || listen.status != ListenStatus.loading);
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(listen.activeKey, '2.71');
    expect(listen.status, ListenStatus.loading);
    await listen.toggle(
      pages[1],
      lang: ContentLanguage.en,
      settings: Settings(),
    );
    expect(listen.status, isNot(ListenStatus.idle));
    expect(listen.paused, isTrue);
    await listen.resume();
    await idle(listen);
    expect(heardVerses(backend), ['2.70', '2.71', '2.72']);
  });

  test('Next on screen moves Listen along instead of stopping it', () async {
    final (:listen, :backend, :turned) = setUpListen();
    unawaited(
      listen.toggle(
        pages.first,
        lang: ContentLanguage.en,
        settings: Settings(),
        turn: turnFor(listen, turned),
        playOn: const PlayOn(),
      ),
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    // The reader swipes to 2.72 while 2.70 plays.
    await listen.leave(pages[2]);
    await idle(listen);
    expect(heardVerses(backend), containsAllInOrder(['2.70', '2.72']));
    expect(heardVerses(backend), isNot(contains('3.1')));
  });
}

/// Serves [slow] paths only after the others, like a slow connection.
class _SlowFor extends FakeFetcher {
  _SlowFor(this.slow, super.files, {this.wait = 60});
  final Set<String> slow;
  final int wait;

  @override
  Future<List<int>> get(
    String path, {
    void Function(int received)? onBytes,
  }) async {
    if (slow.contains(path)) {
      await Future<void>.delayed(Duration(milliseconds: wait));
    }
    return super.get(path, onBytes: onBytes);
  }
}
