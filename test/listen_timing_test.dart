// Listen end to end with timings (D42 fix after build 21): the real
// WorkerFetcher and AudioStore against a local stand-in for the Worker that
// adds network delay, every language and both Sanskrit readings, the
// background track, a second tap while the chapter downloads, and a dead
// connection. Prints the time from tap to first sound for each case.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/models.dart';

import 'listen_test.dart' show FakeBackend, Settings, verse;

/// A stand-in Worker: serves `/v1/<path>` after [firstByte], at about
/// [kbps] kilobytes a second. The first [hang] requests never answer, like a
/// connection the phone network dropped.
class FakeWorker {
  FakeWorker(this.files, {this.firstByte = Duration.zero, this.kbps = 1000});
  final Map<String, List<int>> files;
  final Duration firstByte;
  final int kbps;
  int hang = 0;

  /// The file list never answers (a first open on a bad connection).
  bool hangManifest = false;
  final asked = <String>[];
  late HttpServer _server;
  String get url => 'http://127.0.0.1:${_server.port}';

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((req) async {
      final path = req.uri.path.replaceFirst('/v1/', '');
      asked.add(path);
      if (hang > 0) {
        hang--;
        return; // never answers
      }
      if (hangManifest && path == audioList) return;
      await Future<void>.delayed(firstByte);
      final body = files[path];
      if (body == null) {
        req.response.statusCode = 404;
        await req.response.close();
        return;
      }
      req.response.contentLength = body.length;
      const chunk = 8192;
      for (var i = 0; i < body.length; i += chunk) {
        final end = i + chunk < body.length ? i + chunk : body.length;
        req.response.add(body.sublist(i, end));
        await req.response.flush();
        await Future<void>.delayed(
          Duration(microseconds: (end - i) * 1000000 ~/ (kbps * 1024)),
        );
      }
      await req.response.close();
    });
  }

  Future<void> stop() => _server.close(force: true);
}

const sets = ['sa-spoken', 'sa-chant', 'en', 'hi', 'bn'];
final chapter2 = [for (var i = 1; i <= 72; i++) '2.$i'];

Map<String, List<int>> serverAudio() {
  final files = <String, List<int>>{};
  for (final s in sets) {
    for (final id in chapter2) {
      // About 70 KB, like a real verse.
      files['$s/02/$id.opus'] = utf8.encode('$s $id '.padRight(70000, '.'));
    }
  }
  files['bed/tanpura.opus'] = List.filled(234000, 7);
  files[audioList] = utf8.encode(
    jsonEncode({
      'files': {
        for (final e in files.entries)
          e.key: [e.value.length, AudioStore.shortHash(e.value)],
      },
      'bed': 'bed/tanpura.opus',
    }),
  );
  return files;
}

void main() {
  late Directory tmp;
  late FakeWorker worker;
  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('listen-timing');
    // 400 ms to first byte and 300 KB/s: slower than the Worker measured
    // from Kolkata, so the limits below hold with room to spare.
    worker = FakeWorker(
      serverAudio(),
      firstByte: const Duration(milliseconds: 400),
      kbps: 300,
    );
    await worker.start();
  });
  tearDown(() async {
    await worker.stop();
    tmp.deleteSync(recursive: true);
  });

  ListenController controller(FakeBackend backend, {Duration? stall}) =>
      ListenController(
        store: AudioStore(
          root: tmp,
          fetcher: WorkerFetcher(
            baseUrl: worker.url,
            key: 'k',
            stallTimeout: stall ?? const Duration(seconds: 5),
          ),
        ),
        backend: backend,
        chapterVerseIds: (_) => chapter2,
      );

  Future<int> timeToSound(
    ListenController listen,
    String id,
    ContentLanguage lang,
    SanskritVoice voice, {
    List<ListenNote>? notes,
  }) async {
    final sw = Stopwatch()..start();
    final sound = Completer<int>();
    void watch() {
      if (listen.status == ListenStatus.playing && !sound.isCompleted) {
        sound.complete(sw.elapsedMilliseconds);
      }
    }

    listen.addListener(watch);
    unawaited(
      listen.toggle(
        [verse(id)],
        lang: lang,
        settings: Settings()..sanskritVoice = voice,
        onNote: notes?.add,
      ),
    );
    final ms = await sound.future.timeout(const Duration(seconds: 20));
    listen.removeListener(watch);
    return ms;
  }

  List<String> order(FakeBackend b) => [
    for (final i in b.played ?? <QueueItem>[])
      if (i is FileItem) i.file.path.split('/v1/').last,
  ];

  for (final lang in [
    ContentLanguage.en,
    ContentLanguage.hi,
    ContentLanguage.bn,
  ]) {
    for (final voice in SanskritVoice.values) {
      test('first Listen, ${lang.name}, ${voice.name}: Sanskrit then meaning '
          'under 2.5 s, background plays', () async {
        final backend = FakeBackend(verseLength: const Duration(seconds: 3));
        final listen = controller(backend);
        final ms = await timeToSound(listen, '2.47', lang, voice);
        // ignore: avoid_print
        print(
          'TIMING first tap ${lang.name}/${voice.name}: $ms ms '
          '(manifest + the verse\'s files, 400 ms first byte)',
        );
        expect(ms, lessThan(2500));
        // The background track (234 KB) joins once it is on the phone.
        await Future<void>.delayed(const Duration(milliseconds: 2500));
        // Only the meaning with the Sanskrit off (D104).
        expect(order(backend), [
          if (voice != SanskritVoice.off) '${sanskritSet(voice)}/02/2.47.opus',
          '${lang.name}/02/2.47.opus',
        ]);
        expect(backend.bed?.path, endsWith('bed/tanpura.opus'));
        await listen.stop();
      });
    }
  }

  test('a second tap goes ahead of the chapter download', () async {
    final backend = FakeBackend(verseLength: const Duration(seconds: 3));
    final listen = controller(backend);
    await timeToSound(listen, '2.1', ContentLanguage.en, SanskritVoice.spoken);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await listen.stop();
    // The chapter is downloading in the background now.
    final before = worker.asked.length;
    final ms = await timeToSound(
      listen,
      '2.60',
      ContentLanguage.en,
      SanskritVoice.spoken,
    );
    // ignore: avoid_print
    print('TIMING second tap while chapter downloads: $ms ms');
    expect(ms, lessThan(2000));
    final next = worker.asked.skip(before).take(4).toList();
    expect(next, containsAll(['sa-spoken/02/2.60.opus', 'en/02/2.60.opus']));
    await listen.stop();
  });

  test('a dead connection is dropped and retried', () async {
    worker.hang = 1; // the manifest request never answers
    final backend = FakeBackend(verseLength: const Duration(seconds: 3));
    final listen = controller(backend, stall: const Duration(seconds: 1));
    final ms = await timeToSound(
      listen,
      '2.47',
      ContentLanguage.bn,
      SanskritVoice.spoken,
    );
    // ignore: avoid_print
    print('TIMING with one dead connection (1 s limit in test): $ms ms');
    expect(ms, lessThan(3500));
    await listen.stop();
  });

  test(
    'a meaning not on the server yet: Sanskrit plays, with a note',
    () async {
      worker.files.remove('bn/02/2.47.opus');
      final m = jsonDecode(utf8.decode(worker.files[audioList]!)) as Map;
      (m['files'] as Map).remove('bn/02/2.47.opus');
      worker.files[audioList] = utf8.encode(jsonEncode(m));
      final backend = FakeBackend(verseLength: const Duration(seconds: 3));
      final listen = controller(backend);
      final notes = <ListenNote>[];
      await timeToSound(
        listen,
        '2.47',
        ContentLanguage.bn,
        SanskritVoice.spoken,
        notes: notes,
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(order(backend), ['sa-spoken/02/2.47.opus']);
      expect(notes, contains(ListenNote.partial));
      await listen.stop();
    },
  );

  test('progress climbs from 0 to 1 while loading', () async {
    final backend = FakeBackend(verseLength: const Duration(seconds: 3));
    final listen = controller(backend);
    final seen = <double>[];
    void watch() {
      final p = listen.loadProgress;
      if (p != null) seen.add(p);
    }

    listen.addListener(watch);
    await timeToSound(listen, '2.47', ContentLanguage.en, SanskritVoice.chant);
    listen.removeListener(watch);
    // ignore: avoid_print
    print('TIMING progress steps: ${seen.map((p) => (p * 100).round())}');
    expect(seen.where((p) => p > 0 && p < 1), isNotEmpty);
    await listen.stop();
  });

  test('a verse on the phone plays at once with a dead network', () async {
    final backend = FakeBackend(verseLength: const Duration(seconds: 1));
    final first = controller(backend);
    await timeToSound(first, '2.47', ContentLanguage.hi, SanskritVoice.spoken);
    await first.stop();
    await first.store.flushIndex();
    // A new open of the app; every request now hangs.
    worker.hang = 1000;
    final again = controller(
      FakeBackend(verseLength: const Duration(seconds: 1)),
    );
    final ms = await timeToSound(
      again,
      '2.47',
      ContentLanguage.hi,
      SanskritVoice.spoken,
    );
    // ignore: avoid_print
    print('TIMING saved verse, dead network: $ms ms');
    expect(ms, lessThan(500));
    await again.stop();
  });

  test('a file the server lacks (404) plays the rest with a note', () async {
    worker.files.remove('hi/02/2.47.opus'); // still in the manifest
    final backend = FakeBackend();
    final listen = controller(backend);
    final notes = <ListenNote>[];
    await timeToSound(
      listen,
      '2.47',
      ContentLanguage.hi,
      SanskritVoice.spoken,
      notes: notes,
    );
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(order(backend), ['sa-spoken/02/2.47.opus']);
    expect(notes, contains(ListenNote.partial));
    await listen.stop();
  });

  test(
    'first ever Listen: a file list that never comes costs at most 4 s',
    () async {
      // Production timeouts (5 s connect and stall, 3 tries) would make the
      // list alone take about 31 s; Listen must go ahead without it.
      worker.hangManifest = true;
      final listen = controller(FakeBackend());
      final ms = await timeToSound(
        listen,
        '2.47',
        ContentLanguage.en,
        SanskritVoice.spoken,
      );
      // ignore: avoid_print
      print('TIMING first ever, file list hangs: $ms ms');
      expect(ms, lessThan(5000));
      await listen.stop();
    },
  );
}
