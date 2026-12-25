import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/audio/media_session.dart';
import 'package:shashwat/audio/opus_length.dart';
import 'package:shashwat/audio/player_art.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/l10n/app_localizations.dart';

import 'listen_test.dart';

/// The smallest Ogg Opus file that says it plays for [ms].
List<int> opus(int ms) {
  Uint8List page(int samples, List<int> body) {
    final b = Uint8List(28 + body.length);
    b.setAll(0, 'OggS'.codeUnits);
    ByteData.sublistView(b).setInt64(6, samples, Endian.little);
    b[26] = 1;
    b[27] = body.length;
    b.setAll(28, body);
    return b;
  }

  return [
    ...page(0, [...'OpusHead'.codeUnits, 1, 1, 0x38, 1, 0, 0, 0, 0, 0, 0, 0]),
    ...page(ms * 48 + 312, List.filled(40, 7)),
  ];
}

/// A server with audio files of these lengths in ms.
Map<String, List<int>> opusServer(Map<String, int> lengths) {
  final files = {for (final e in lengths.entries) e.key: opus(e.value)};
  files[audioList] = utf8.encode(
    jsonEncode({
      'files': {
        for (final e in files.entries)
          e.key: [e.value.length, AudioStore.shortHash(e.value)],
      },
    }),
  );
  return files;
}

/// A backend whose phone signals are sent by the test.
class PhoneBackend extends FakeBackend implements PhoneSounds {
  PhoneBackend() : super(verseLength: const Duration(minutes: 1));
  late void Function(PhoneSound sound) signal;
  @override
  set onPhoneSound(void Function(PhoneSound sound)? callback) =>
      signal = callback!;
}

/// A backend with a position, moved by the test.
class SeekBackend extends FakeBackend implements AudioSeeking {
  SeekBackend() : super(verseLength: Duration.zero);

  /// Completed by the test when the verse has played.
  var ended = Completer<void>();
  late void Function(int) item;
  @override
  var place = (index: 0, position: Duration.zero);

  void at(int index, int ms) =>
      place = (index: index, position: Duration(milliseconds: ms));

  @override
  Future<void> play(List<QueueItem> items, void Function(int) onItem) {
    item = onItem;
    ended = Completer<void>();
    at(0, 0);
    onItem(0);
    return ended.future;
  }

  @override
  Future<void> seek(int index, Duration position) async =>
      place = (index: index, position: position);

  @override
  Future<void> stop() async => ended.isCompleted ? null : ended.complete();
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('media'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('phone controls show the verse with Pause and Play', () async {
    final paths = ['sa-spoken/02/2.47.opus', 'en/02/2.47.opus'];
    final backend = FakeBackend(verseLength: const Duration(milliseconds: 300));
    final listen = ListenController(
      store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles(paths))),
      backend: backend,
      chapterVerseIds: (_) => ['2.47'],
    );
    final session = ListenMediaSession(
      listen,
      titleFor: (id) => 'Verse $id',
      appLine: () => 'Shashwat · Bhagavad Gita',
    );
    final run = listen.toggle(
      [verse('2.47')],
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = false,
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(session.mediaItem.value!.title, 'Verse 2.47');
    expect(session.mediaItem.value!.artist, 'Shashwat · Bhagavad Gita');
    var s = session.playbackState.value;
    expect(s.playing, isTrue);
    expect(s.controls, [MediaControl.pause]);

    await session.pause();
    s = session.playbackState.value;
    expect(s.playing, isFalse);
    expect(s.controls, [MediaControl.play]);
    expect(backend.pauses, 1);

    await session.play();
    expect(session.playbackState.value.playing, isTrue);
    expect(backend.resumes, 1);

    // A phone call pauses the player: the notification offers Play.
    backend.external(false);
    s = session.playbackState.value;
    expect(s.playing, isFalse);
    expect(s.controls, [MediaControl.play]);
    backend.external(true);
    expect(session.playbackState.value.playing, isTrue);

    await session.stop();
    await run;
    s = session.playbackState.value;
    expect(s.processingState, AudioProcessingState.idle);
    expect(listen.status, ListenStatus.idle);
  });

  test(
    'a call keeps the player protected, any other pause gives it up (D97)',
    () async {
      final paths = ['sa-spoken/02/2.47.opus', 'en/02/2.47.opus'];
      final backend = PhoneBackend();
      final listen = ListenController(
        store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles(paths))),
        backend: backend,
        chapterVerseIds: (_) => ['2.47'],
      );
      // What Android's side is told, in order.
      final told = <String>[];
      final session = ListenMediaSession(
        listen,
        titleFor: (id) => id,
        appLine: () => 'Shashwat',
        keepProtected: (keep) async => told.add(keep ? 'keep' : 'give up'),
        keepFor: const Duration(milliseconds: 80),
      );
      final sub = session.playbackState.listen((s) {
        final now = s.playing ? 'playing' : 'paused';
        if (told.lastOrNull != now) told.add(now);
      });
      Future<List<String>> after(void Function() what, [int ms = 10]) async {
        told.clear();
        what();
        await Future<void>.delayed(Duration(milliseconds: ms));
        return [...told];
      }

      unawaited(
        listen.toggle(
          [verse('2.47')],
          lang: ContentLanguage.en,
          settings: Settings()..bedOn = false,
        ),
      );
      while (listen.status != ListenStatus.playing) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      // The setting is always in place before the pause it is for.
      expect(await after(() => backend.signal(PhoneSound.borrowed)), [
        'keep',
        'paused',
      ]);
      expect(await after(() => backend.signal(PhoneSound.returned)), [
        'playing',
      ]);
      expect(await after(session.pause), ['give up', 'paused']);
      expect(await after(session.play), ['playing']);

      // Headphones out, or Pause pressed, during a call: given up at once.
      // audio_service does that only as playing turns into paused.
      for (final end in [
        () => backend.signal(PhoneSound.gone),
        () => unawaited(session.pause()),
      ]) {
        expect(await after(() => backend.signal(PhoneSound.borrowed)), [
          'keep',
          'paused',
        ]);
        expect(await after(end), ['give up', 'playing', 'paused']);
        expect(await after(() => backend.signal(PhoneSound.returned)), isEmpty);
        expect(await after(session.play), ['playing']);
      }

      // A very long call: given up when the time is over, once.
      expect(await after(() => backend.signal(PhoneSound.borrowed), 200), [
        'keep',
        'paused',
        'give up',
        'playing',
        'paused',
      ]);
      expect(await after(() => backend.signal(PhoneSound.returned)), [
        'playing',
      ]);
      // The next call has its own time.
      expect(await after(() => backend.signal(PhoneSound.borrowed)), [
        'keep',
        'paused',
      ]);
      // Stopped meanwhile: nothing fires later, and a new player is told again.
      await session.stop();
      expect(await after(() {}, 120), isEmpty);
      await sub.cancel();
    },
  );

  test('the progress bar covers the verse and can be dragged (D92)', () async {
    Duration ms(int n) => Duration(milliseconds: n);
    final backend = SeekBackend();
    final files = opusServer({
      'sa-spoken/02/2.47.opus': 8000,
      'en/02/2.47.opus': 12000,
    });
    final listen = ListenController(
      store: AudioStore(root: tmp, fetcher: FakeFetcher(files)),
      backend: backend,
      chapterVerseIds: (_) => ['2.47'],
    );
    final session = ListenMediaSession(
      listen,
      titleFor: (id) => 'Verse $id',
      appLine: () => 'Shashwat',
    );
    PlaybackState state() => session.playbackState.value;
    final run = listen.toggle(
      [verse('2.47')],
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = false,
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(ms(5));
    }
    // Sent apart, newest last, or they can reach the phone out of order.
    expect(session.mediaItem.value!.duration, isNull);
    await Future<void>.delayed(ListenMediaSession.itemGap);
    // Sanskrit, half a second, then the meaning.
    expect(session.mediaItem.value!.duration, ms(20500));
    expect(state().systemActions, {MediaAction.seek});

    // The meaning starts: the bar is at its place in the whole verse.
    backend.at(2, 0);
    backend.item(2);
    expect(state().updatePosition, ms(8500));

    // Paused half way through it, then dragged back into the Sanskrit.
    backend.at(2, 4000);
    await session.pause();
    expect(state().updatePosition, ms(12500));
    await session.seek(ms(3000));
    expect(backend.place, (index: 0, position: ms(3000)));
    expect(state().updatePosition, ms(3000));
    expect(state().playing, isFalse);

    await session.seek(ms(10000));
    expect(backend.place, (index: 2, position: ms(1500)));
    // To the very end: the last moment still plays, so the verse ends itself.
    await session.seek(ms(99999));
    expect(backend.place, (index: 2, position: ms(11700)));

    await session.stop();
    await run;
    expect(listen.verseLength, isNull);
  });

  test('the next verse on the page starts its own bar (D92)', () async {
    final backend = SeekBackend();
    final listen = ListenController(
      store: AudioStore(
        root: tmp,
        fetcher: FakeFetcher(
          opusServer({
            'sa-spoken/02/2.47.opus': 8000,
            'en/02/2.47.opus': 12000,
            'sa-spoken/02/2.48.opus': 5000,
            'en/02/2.48.opus': 6000,
          }),
        ),
      ),
      backend: backend,
      chapterVerseIds: (_) => ['2.47', '2.48'],
    );
    final session = ListenMediaSession(
      listen,
      titleFor: (id) => 'Verse $id',
      appLine: () => 'Shashwat',
      artFor: (id) async => Uri.file('/$id.webp'),
    );
    final run = listen.toggle(
      [verse('2.47'), verse('2.48')],
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = false,
    );
    while (session.playbackState.value.systemActions.isEmpty ||
        listen.versePosition == Duration.zero) {
      backend.at(2, 11900);
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    backend.ended.complete();
    while (session.mediaItem.value!.artUri != Uri.file('/2.48.webp')) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final item = session.mediaItem.value!;
    expect(item.title, 'Verse 2.48');
    // It opens with the pause after the verse before.
    expect(item.duration, const Duration(milliseconds: 12000));
    expect(session.playbackState.value.updatePosition, Duration.zero);
    await session.stop();
    await run;
  });

  test('Previous and Next on the player step through verses (D92)', () async {
    Duration ms(int n) => Duration(milliseconds: n);
    final backend = SeekBackend();
    final ids = ['2.47', '2.48', '2.49'];
    final listen = ListenController(
      store: AudioStore(
        root: tmp,
        fetcher: FakeFetcher(
          opusServer({
            for (final id in ids) ...{
              'sa-spoken/02/$id.opus': 8000,
              'en/02/$id.opus': 12000,
            },
          }),
        ),
      ),
      backend: backend,
      chapterVerseIds: (_) => ids,
    );
    final session = ListenMediaSession(
      listen,
      titleFor: (id) => id,
      appLine: () => 'Shashwat',
    );
    // Two pages: 2.47 and 2.48 together, then 2.49.
    final pages = [
      [verse('2.47'), verse('2.48')],
      [verse('2.49')],
    ];
    var page = 0;
    List<Verse>? turn(List<Verse> from, int by, {bool look = false}) {
      final to = page + by;
      if (to < 0 || to >= pages.length) return null;
      if (!look) {
        page = to;
        unawaited(listen.leave(pages[to]));
      }
      return pages[to];
    }

    Future<void> playing(String id) async {
      while (session.mediaItem.value?.title != id ||
          session.playbackState.value.systemActions.isEmpty ||
          listen.status != ListenStatus.playing) {
        await Future<void>.delayed(ms(5));
      }
      await Future<void>.delayed(ms(5));
    }

    List<MediaControl> controls() => session.playbackState.value.controls;
    unawaited(
      listen.toggle(
        pages.first,
        lang: ContentLanguage.en,
        settings: Settings()..bedOn = false,
        turn: turn,
      ),
    );
    await playing('2.47');
    // Nothing before the first verse: no button that does nothing.
    expect(controls(), [MediaControl.pause, MediaControl.skipToNext]);
    await session.skipToNext().timeout(ms(50), onTimeout: () {});
    await playing('2.48');
    expect(page, 0);
    // Next while paused plays the next verse.
    await session.pause();
    await session.skipToNext().timeout(ms(50), onTimeout: () {});
    await playing('2.49');
    expect(page, 1);
    expect(listen.paused, isFalse);
    expect(controls(), [MediaControl.skipToPrevious, MediaControl.pause]);

    // Well into the verse, Previous starts it again; then it goes back.
    backend.at(2, 1000);
    await session.skipToPrevious();
    expect(backend.place, (index: 0, position: Duration.zero));
    expect(listen.currentVerseId, '2.49');
    await session.skipToPrevious().timeout(ms(50), onTimeout: () {});
    await playing('2.48');
    expect(page, 0);
    await session.stop();
  });

  test('a file that is not Ogg Opus has no length, and no bar', () async {
    final f = File('${tmp.path}/x')..writeAsStringSync('OggS not audio');
    expect(await opusLength(f), isNull);
    expect(await opusLength(File('${tmp.path}/none')), isNull);
    f.writeAsBytesSync(opus(1234));
    expect(await opusLength(f), const Duration(milliseconds: 1234));
  });

  test('while audio downloads the service already counts as playing', () async {
    final listen = ListenController(
      store: AudioStore(
        root: tmp,
        fetcher: FakeFetcher(
          serverFiles(['sa-spoken/02/2.47.opus', 'en/02/2.47.opus']),
          delay: const Duration(milliseconds: 300),
        ),
      ),
      backend: FakeBackend(),
      chapterVerseIds: (_) => ['2.47'],
    );
    final session = ListenMediaSession(
      listen,
      titleFor: (id) => 'Verse $id',
      appLine: () => 'Shashwat · Bhagavad Gita',
    );
    final run = listen.toggle(
      [verse('2.47')],
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = false,
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(listen.status, ListenStatus.loading);
    final s = session.playbackState.value;
    expect(s.playing, isTrue);
    expect(s.processingState, AudioProcessingState.loading);
    expect(s.controls, [MediaControl.pause]);
    await run;
  });

  test('after Stop a leftover player is cleared, once (D90)', () async {
    var cleared = 0;
    final listen = ListenController(
      store: AudioStore(
        root: tmp,
        fetcher: FakeFetcher(
          serverFiles(['sa-spoken/02/2.47.opus', 'en/02/2.47.opus']),
        ),
      ),
      backend: FakeBackend(verseLength: const Duration(milliseconds: 300)),
      chapterVerseIds: (_) => ['2.47'],
    );
    final session = ListenMediaSession(
      listen,
      titleFor: (id) => 'Verse $id',
      appLine: () => 'Shashwat · Bhagavad Gita',
      clearPlayer: () async => cleared++,
    );
    final run = listen.toggle(
      [verse('2.47')],
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = false,
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await session.stop();
    await run;
    expect(cleared, 0);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(cleared, 1);
  });

  test('the player shows the verse\'s own picture (D91)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final art = PlayerArt(Directory('${tmp.path}/art'));
    final uri = (await art.fileFor('2.47'))!;
    expect(
      File.fromUri(uri).readAsBytesSync(),
      File('assets/cards/2.47.webp').readAsBytesSync(),
    );
    final listen = ListenController(
      store: AudioStore(
        root: tmp,
        fetcher: FakeFetcher(
          serverFiles(['sa-spoken/02/2.47.opus', 'en/02/2.47.opus']),
        ),
      ),
      backend: FakeBackend(verseLength: const Duration(milliseconds: 900)),
      chapterVerseIds: (_) => ['2.47'],
    );
    final session = ListenMediaSession(
      listen,
      titleFor: (id) => 'Verse $id',
      appLine: () => 'Shashwat · Bhagavad Gita',
      artFor: art.fileFor,
    );
    final run = listen.toggle(
      [verse('2.47')],
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = false,
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await Future<void>.delayed(ListenMediaSession.itemGap);
    expect(session.mediaItem.value!.artUri, uri);
    await session.stop();
    await run;
  });

  test(
    'while Listen plays on, the line under the verse shows time left (D93)',
    () async {
      final ids = ['2.47', '2.48'];
      final paths = [
        for (final id in ids) ...['sa-spoken/02/$id.opus', 'en/02/$id.opus'],
      ];
      final listen = ListenController(
        store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles(paths))),
        // Real time: long enough that a busy computer checks the bar while
        // the first verse still plays.
        backend: FakeBackend(verseLength: const Duration(milliseconds: 2000)),
        chapterVerseIds: (_) => ids,
      );
      final session = ListenMediaSession(
        listen,
        titleFor: (id) => 'Verse $id',
        appLine: () => 'Shashwat · Bhagavad Gita',
        sessionLine: (m) => '$m min left · Shashwat',
      );
      var shown = [verse('2.47')];
      final run = listen.toggle(
        shown,
        lang: ContentLanguage.en,
        settings: Settings()..bedOn = false,
        turn: (group, step, {look = false}) {
          final i = ids.indexOf(group.first.id) + step;
          if (i < 0 || i >= ids.length) return null;
          final next = [verse(ids[i])];
          if (!look) shown = next;
          return next;
        },
        playOn: const PlayOn(),
      );
      while (listen.status != ListenStatus.playing) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(listen.playingOn, isTrue);
      // The player is sent at most every itemGap.
      await Future<void>.delayed(ListenMediaSession.itemGap * 1.5);
      expect(
        session.mediaItem.value!.artist,
        matches(r'^\d+ min left · Shashwat$'),
      );
      // The bar stays the verse's own (D92).
      expect(session.mediaItem.value!.title, 'Verse 2.47');
      await run;
      expect(listen.status, ListenStatus.idle);
    },
  );

  test('one verse at a time keeps the app line', () async {
    final listen = ListenController(
      store: AudioStore(
        root: tmp,
        fetcher: FakeFetcher(
          serverFiles(['sa-spoken/02/2.47.opus', 'en/02/2.47.opus']),
        ),
      ),
      backend: FakeBackend(verseLength: const Duration(milliseconds: 300)),
      chapterVerseIds: (_) => ['2.47'],
    );
    final session = ListenMediaSession(
      listen,
      titleFor: (id) => 'Verse $id',
      appLine: () => 'Shashwat · Bhagavad Gita',
      sessionLine: (m) => '$m min left · Shashwat',
    );
    final run = listen.toggle(
      [verse('2.47')],
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = false,
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(session.mediaItem.value!.artist, 'Shashwat · Bhagavad Gita');
    await run;
  });

  test('the time-left line names the app in every language (D93)', () {
    for (final code in ['en', 'hi', 'bn']) {
      final l10n = lookupAppLocalizations(Locale(code));
      expect(l10n.playerMinutesLeft('18'), contains('18'));
      expect(l10n.playerMinutesLeft('18'), endsWith(l10n.appName));
    }
  });

  test('the player names the app in every language (D91)', () {
    for (final code in ['en', 'hi', 'bn']) {
      final l10n = lookupAppLocalizations(Locale(code));
      expect(l10n.playerAppLine, startsWith('${l10n.appName} · '));
    }
  });

  // D90: release builds drop icons nobody asks to keep, and Android 13 and
  // later then refuse the whole player. The build of the Play bundle checks
  // the real file too (tools/check_player_icons.py).
  test('release builds keep every icon the phone player needs', () {
    final keep = File('android/app/src/main/res/raw/keep.xml')
        .readAsStringSync();
    final kept = RegExp('tools:keep="([^"]*)"')
        .firstMatch(keep)!
        .group(1)!
        .split(',')
        .map((s) => s.trim());
    for (final icon in [
      MediaControl.pause.androidIcon,
      MediaControl.play.androidIcon,
      MediaControl.skipToNext.androidIcon,
      MediaControl.skipToPrevious.androidIcon,
      'drawable/ic_stat_listen',
    ]) {
      expect(
        kept.any(
          (k) => RegExp('^${k.replaceAll('*', '.*')}\$').hasMatch('@$icon'),
        ),
        isTrue,
        reason: '$icon is not in keep.xml',
      );
    }
  });
}
