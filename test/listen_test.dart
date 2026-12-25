// Listen mode (D31, D42): downloads checked against the manifest, files kept
// in the same layout as the server, playlist order, offline note, and the
// Worker signature.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/models.dart';

class FakeFetcher implements AudioFetcher {
  FakeFetcher(this.files, {this.delay = Duration.zero});
  final Map<String, List<int>> files;
  final Duration delay;
  bool offline = false;
  final asked = <String>[];

  @override
  Future<List<int>> get(
    String path, {
    void Function(int received)? onBytes,
  }) async {
    asked.add(path);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (offline) throw AudioFetchError('no network', offline: true);
    final f = files[path];
    if (f == null) throw AudioFetchError('404');
    return f;
  }
}

class FakeBackend implements AudioBackend {
  FakeBackend({this.verseLength = const Duration(milliseconds: 20)});

  /// How long each verse "plays".
  final Duration verseLength;
  List<QueueItem>? played;
  File? bed;
  @override
  Future<void> play(List<QueueItem> items, void Function(int) onItem) async {
    (played ??= []).addAll(items);
    for (var i = 0; i < items.length; i++) {
      onItem(i);
    }
    // Real playback takes time; let other work (the background track) run.
    await Future<void>.delayed(verseLength);
  }

  @override
  Future<void> stop() async {}
  void Function(bool playing)? _external;
  @override
  set onExternalChange(void Function(bool playing)? callback) =>
      _external = callback;

  /// The phone pauses (a call) or resumes the voice by itself.
  void external(bool playing) => _external?.call(playing);

  int pauses = 0;
  int resumes = 0;
  @override
  Future<void> pause() async => pauses++;
  @override
  Future<void> resume() async => resumes++;
  @override
  Future<void> startBed(File file, double volume) async => bed = file;
  @override
  Future<void> stopBed() async {}
  @override
  Future<void> setBedVolume(double volume) async {}
  @override
  Future<void> dispose() async {}
}

class Settings implements ListenSettings {
  @override
  SanskritVoice sanskritVoice = SanskritVoice.spoken;
  @override
  bool bedOn = true;
  @override
  double bedVolume = 1;
}

Map<String, List<int>> serverFiles(List<String> paths, {String? bed}) {
  final files = <String, List<int>>{
    for (final p in paths) p: utf8.encode('audio of $p'),
    ?bed: utf8.encode('bed'),
  };
  files[audioList] = utf8.encode(
    jsonEncode({
      'files': {
        for (final e in files.entries)
          e.key: [e.value.length, AudioStore.shortHash(e.value)],
      },
      'bed': ?bed,
    }),
  );
  return files;
}

Verse verse(String id) => Verse.fromJson({
  'id': id,
  'chapter': int.parse(id.split('.').first),
  'verse': int.parse(id.split('.').last),
});

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('listen'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('paths mirror the server layout', () {
    expect(verseFile('en', '2.47'), 'en/02/2.47.opus');
    expect(verseFile('sa-spoken', '18.66'), 'sa-spoken/18/18.66.opus');
    expect(sanskritSet(SanskritVoice.chant), 'sa-chant');
  });

  test(
    'a download is kept, reused offline, and re-fetched when changed',
    () async {
      final files = serverFiles(['en/02/2.47.opus']);
      final fetch = FakeFetcher(files);
      final store = AudioStore(root: tmp, fetcher: fetch);
      await store.manifest();
      final f = await store.ensure('en/02/2.47.opus');
      expect(f.path, endsWith('/v1/en/02/2.47.opus'));
      expect(await f.readAsString(), 'audio of en/02/2.47.opus');
      await store.flushIndex();

      // A new open of the app, offline: plays from the phone.
      final offline = FakeFetcher(files)..offline = true;
      final again = AudioStore(root: tmp, fetcher: offline);
      expect(await again.manifest(), isNotNull);
      expect(await again.has('en/02/2.47.opus'), isTrue);
      await again.ensure('en/02/2.47.opus');
      // The list was saved minutes ago: no request at all (D74).
      expect(offline.asked, isEmpty);

      // The verse is re-recorded: new checksum, fetched again.
      final changed = serverFiles([])
        ..['en/02/2.47.opus'] = utf8.encode('new take');
      changed[audioList] = utf8.encode(
        jsonEncode({
          'files': {
            'en/02/2.47.opus': [
              8,
              AudioStore.shortHash(utf8.encode('new take')),
            ],
          },
        }),
      );
      final third = AudioStore(root: tmp, fetcher: FakeFetcher(changed));
      // A saved copy is returned at once and refreshed in the background;
      // wait for the server copy so the check below is not a race.
      await third.manifest(refresh: true);
      expect(await third.has('en/02/2.47.opus'), isFalse);
      expect(
        await (await third.ensure('en/02/2.47.opus')).readAsString(),
        'new take',
      );
    },
  );

  test('a stopped "Download all" resumes: kept files are skipped and the '
      'percentage starts where it got to (D70)', () async {
    final paths = [for (var v = 1; v <= 10; v++) 'en/02/2.$v.opus'];
    final files = serverFiles(paths);
    final first = AudioStore(root: tmp, fetcher: FakeFetcher(files));
    await first.manifest();
    // The app is closed after 4 of 10 files.
    for (final p in paths.take(4)) {
      await first.ensure(p);
    }
    await first.flushIndex();

    final fetch = FakeFetcher(files);
    final again = AudioStore(root: tmp, fetcher: fetch);
    await again.manifest();
    fetch.asked.clear();
    final progress = <double>[];
    await again.fetchMissing(
      paths,
      onProgress: (done, total) => progress.add(done / total),
    );
    expect(fetch.asked, paths.skip(4).toList());
    expect(progress.first, 0.4);
    expect(progress.last, 1.0);
  });

  test('a corrupt download is refused and never kept', () async {
    final files = serverFiles(['en/02/2.47.opus']);
    files['en/02/2.47.opus'] = utf8.encode('cut off');
    final store = AudioStore(root: tmp, fetcher: FakeFetcher(files));
    await store.manifest();
    expect(
      () => store.ensure('en/02/2.47.opus'),
      throwsA(isA<AudioFetchError>()),
    );
    expect(File('${tmp.path}/v1/en/02/2.47.opus').existsSync(), isFalse);
  });

  test(
    'a group plays Sanskrit then meaning, verse by verse, with gaps',
    () async {
      final paths = [
        for (final id in ['2.20', '2.21']) ...[
          'sa-spoken/02/$id.opus',
          'hi/02/$id.opus',
        ],
      ];
      // Verses play long enough for the background track to arrive and
      // start, as on a phone (a 20 ms "verse" raced the track on CI).
      final backend = FakeBackend(
        verseLength: const Duration(milliseconds: 300),
      );
      final listen = ListenController(
        store: AudioStore(
          root: tmp,
          fetcher: FakeFetcher(serverFiles(paths, bed: 'bed/flute.opus')),
        ),
        backend: backend,
        chapterVerseIds: (_) => ['2.20', '2.21'],
      );
      List<Verse>? heard;
      await listen.toggle(
        [verse('2.20'), verse('2.21')],
        lang: ContentLanguage.hi,
        settings: Settings(),
        onListened: (v) => heard = v,
      );
      final order = [
        for (final i in backend.played!)
          switch (i) {
            FileItem(:final file) => file.path.split('/v1/').last,
            PauseItem() => 'pause',
          },
      ];
      expect(order, [
        'sa-spoken/02/2.20.opus',
        'pause',
        'hi/02/2.20.opus',
        'pause',
        'sa-spoken/02/2.21.opus',
        'pause',
        'hi/02/2.21.opus',
      ]);
      expect(backend.bed!.path, endsWith('bed/flute.opus'));
      expect(heard!.map((v) => v.id), ['2.20', '2.21']);
      expect(listen.status, ListenStatus.idle);
    },
  );

  test(
    'chant when chosen; offline with nothing saved gives the note',
    () async {
      final backend = FakeBackend();
      final fetch = FakeFetcher(
        serverFiles(['sa-chant/02/2.47.opus', 'en/02/2.47.opus']),
      );
      final listen = ListenController(
        store: AudioStore(root: tmp, fetcher: fetch),
        backend: backend,
        chapterVerseIds: (_) => ['2.47'],
      );
      await listen.toggle(
        [verse('2.47')],
        lang: ContentLanguage.en,
        settings: Settings()..sanskritVoice = SanskritVoice.chant,
      );
      expect(
        (backend.played!.first as FileItem).file.path,
        endsWith('sa-chant/02/2.47.opus'),
      );

      final notes = <ListenNote>[];
      final offline = ListenController(
        store: AudioStore(
          root: Directory('${tmp.path}/empty'),
          fetcher: FakeFetcher({})..offline = true,
        ),
        backend: FakeBackend(),
        chapterVerseIds: (_) => [],
      );
      await offline.toggle(
        [verse('2.47')],
        lang: ContentLanguage.en,
        settings: Settings(),
        onNote: notes.add,
      );
      expect(notes, contains(ListenNote.offline));
      expect(offline.status, ListenStatus.idle);
    },
  );

  test(
    'pause from the phone controls holds before the next verse; Listen resumes',
    () async {
      final paths = [
        for (final id in ['2.20', '2.21']) ...[
          'sa-spoken/02/$id.opus',
          'hi/02/$id.opus',
        ],
      ];
      final backend = FakeBackend(
        verseLength: const Duration(milliseconds: 200),
      );
      final listen = ListenController(
        store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles(paths))),
        backend: backend,
        chapterVerseIds: (_) => ['2.20', '2.21'],
      );
      final group = [verse('2.20'), verse('2.21')];
      List<Verse>? heard;
      final run = listen.toggle(
        group,
        lang: ContentLanguage.hi,
        settings: Settings()..bedOn = false,
        onListened: (v) => heard = v,
      );
      while (listen.status != ListenStatus.playing) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await listen.pause();
      expect(listen.paused, isTrue);
      expect(backend.pauses, 1);
      // The first verse ends; the second must wait while paused.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(backend.played!.whereType<FileItem>().length, 2);
      expect(listen.status, ListenStatus.playing);
      // Tapping Listen again on the same page carries on, not stop.
      await listen.toggle(
        group,
        lang: ContentLanguage.hi,
        settings: Settings(),
      );
      expect(listen.paused, isFalse);
      expect(backend.resumes, 1);
      await run;
      expect(backend.played!.whereType<FileItem>().length, 4);
      expect(heard!.length, 2);
      expect(listen.status, ListenStatus.idle);
    },
  );

  test('a phone call pauses the player: Listen shows paused, then follows the resume', () async {
    final paths = [
      for (final id in ['2.20', '2.21']) ...[
        'sa-spoken/02/$id.opus',
        'hi/02/$id.opus',
      ],
    ];
    final backend = FakeBackend(verseLength: const Duration(milliseconds: 200));
    final listen = ListenController(
      store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles(paths))),
      backend: backend,
      chapterVerseIds: (_) => ['2.20', '2.21'],
    );
    final run = listen.toggle(
      [verse('2.20'), verse('2.21')],
      lang: ContentLanguage.hi,
      settings: Settings()..bedOn = false,
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    backend.external(false);
    expect(listen.paused, isTrue);
    expect(listen.status, ListenStatus.playing);
    // We never asked the player to pause: the phone did.
    expect(backend.pauses, 0);
    // The next verse waits while the phone has the player paused.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(backend.played!.whereType<FileItem>().length, 2);
    // The call ends and the player carries on by itself.
    backend.external(true);
    expect(listen.paused, isFalse);
    expect(backend.resumes, 0);
    await run;
    expect(backend.played!.whereType<FileItem>().length, 4);
  });

  test('a phone pause before or after Listen is ignored', () async {
    final backend = FakeBackend();
    final listen = ListenController(
      store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles([]))),
      backend: backend,
      chapterVerseIds: (_) => [],
    );
    backend.external(false);
    expect(listen.paused, isFalse);
    expect(listen.status, ListenStatus.idle);
  });

  test('stop while paused ends Listen cleanly', () async {
    final paths = ['sa-spoken/02/2.47.opus', 'en/02/2.47.opus'];
    final listen = ListenController(
      store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles(paths))),
      backend: FakeBackend(verseLength: const Duration(milliseconds: 200)),
      chapterVerseIds: (_) => ['2.47'],
    );
    final run = listen.toggle(
      [verse('2.47')],
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = false,
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await listen.pause();
    await listen.stop();
    await run.timeout(const Duration(seconds: 2));
    expect(listen.paused, isFalse);
    expect(listen.status, ListenStatus.idle);
  });

  test('the signed address matches what the Worker checks', () {
    final f = WorkerFetcher(
      baseUrl: 'https://x.workers.dev',
      key: 'k',
      clock: () => DateTime.fromMillisecondsSinceEpoch(1800000000000),
    );
    final u = f.signedUri('en/02/2.47.opus');
    expect(u.path, '/v1/en/02/2.47.opus');
    expect(u.queryParameters['t'], '1800000000');
    final want = Hmac(
      sha256,
      utf8.encode('k'),
    ).convert(utf8.encode('/v1/en/02/2.47.opus\n1800000000')).toString();
    expect(u.queryParameters['s'], want);
  });
}
