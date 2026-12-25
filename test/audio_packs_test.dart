// Chapter packs (D74): "Download all audio" and the background chapter fetch
// take one request per chapter and set, not one per verse, because every
// request counts toward the free Worker's daily limit shared by all readers.
// Also: the file list is asked for at most once a day.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';

class CountingFetcher implements AudioFetcher {
  CountingFetcher(this.files);
  final Map<String, List<int>> files;
  bool offline = false;
  final asked = <String>[];

  @override
  Future<List<int>> get(
    String path, {
    void Function(int received)? onBytes,
  }) async {
    asked.add(path);
    if (offline) throw AudioFetchError('no network', offline: true);
    final f = files[path];
    if (f == null) throw AudioFetchError('404', notFound: true);
    return f;
  }
}

/// The same format tools/r2/build_packs.py writes.
Uint8List buildPack(List<(String, List<int>)> entries) {
  final header = utf8.encode(
    jsonEncode({
      'files': [
        for (final (p, b) in entries) [p, b.length, AudioStore.shortHash(b)],
      ],
    }),
  );
  final len = ByteData(4)..setUint32(0, header.length);
  return Uint8List.fromList([
    ...utf8.encode('SHPK1\n'),
    ...len.buffer.asUint8List(),
    ...header,
    for (final (_, b) in entries) ...b,
  ]);
}

List<int> audio(String p) => utf8.encode('audio of $p');

/// A server with [paths] as single files, a pack per chapter and set, and a
/// manifest listing both (packs only when [withPacks]).
Map<String, List<int>> server(List<String> paths, {bool withPacks = true}) {
  final files = <String, List<int>>{for (final p in paths) p: audio(p)};
  final groups = <String, List<String>>{};
  for (final p in paths) {
    (groups[packKeyOf(p)!] ??= []).add(p);
  }
  final packs = <String, List<int>>{
    for (final e in groups.entries)
      e.key: buildPack([for (final p in e.value) (p, audio(p))]),
  };
  files[audioList] = utf8.encode(
    jsonEncode({
      'files': {
        for (final p in paths)
          p: [audio(p).length, AudioStore.shortHash(audio(p))],
      },
      if (withPacks)
        'packs': {
          for (final e in packs.entries)
            e.key: [e.value.length, AudioStore.shortHash(e.value)],
        },
    }),
  );
  if (withPacks) {
    for (final e in packs.entries) {
      files[packFile(e.key)] = e.value;
    }
  }
  return files;
}

List<String> chapter(String set, int ch, int verses) => [
  for (var v = 1; v <= verses; v++)
    '$set/${ch.toString().padLeft(2, '0')}/$ch.$v.opus',
];

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('packs'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('pack paths and keys', () {
    expect(packKeyOf('en/02/2.47.opus'), 'en/02');
    expect(packKeyOf('sa-chant/18/18.66.opus'), 'sa-chant/18');
    expect(packKeyOf('bed/tanpura.opus'), isNull);
    expect(packFile('hi/07'), 'packs/hi/07.pack');
  });

  test('reads a pack written by tools/r2/build_packs.py', () {
    final raw = File('test/fixtures/en-02-sample.pack').readAsBytesSync();
    final entries = readPack(raw);
    expect(
      [for (final e in entries) e.path],
      ['en/02/2.2.opus', 'en/02/2.10.opus'],
    );
    for (final e in entries) {
      expect(AudioStore.shortHash(e.bytes), e.hash);
    }
    expect(utf8.decode(entries.first.bytes), startsWith('OggS'));
    expect(
      () => readPack(raw.sublist(0, raw.length - 5)),
      throwsFormatException,
    );
    expect(() => readPack(utf8.encode('OggS nonsense')), throwsFormatException);
  });

  test('"Download all" for 2 chapters x 2 sets takes 4 requests, '
      'not one per verse', () async {
    final paths = [
      ...chapter('sa-spoken', 2, 72),
      ...chapter('en', 2, 72),
      ...chapter('sa-spoken', 18, 78),
      ...chapter('en', 18, 78),
    ];
    final fetch = CountingFetcher(server(paths));
    final store = AudioStore(root: tmp, fetcher: fetch);
    await store.manifest();
    fetch.asked.clear();
    final progress = <double>[];
    final done = await store.fetchMissing(
      paths,
      workers: 4,
      onProgress: (d, t) => progress.add(d / t),
    );
    expect(done, paths.length);
    expect(fetch.asked.toSet(), {
      'packs/sa-spoken/02.pack',
      'packs/en/02.pack',
      'packs/sa-spoken/18.pack',
      'packs/en/18.pack',
    });
    expect(fetch.asked, hasLength(4));
    expect(progress.last, 1.0);
    for (final p in paths) {
      expect(await store.has(p), isTrue, reason: p);
    }
    expect(
      await File('${tmp.path}/v1/en/18/18.66.opus').readAsString(),
      'audio of en/18/18.66.opus',
    );
    // Kept across an app restart.
    await store.flushIndex();
    final again = AudioStore(root: tmp, fetcher: CountingFetcher({}));
    await again.manifest();
    expect(await again.has('sa-spoken/02/2.47.opus'), isTrue);
  });

  test('a verse re-recorded after its pack was built comes on its own; '
      'the stale copy in the pack is never kept', () async {
    final paths = chapter('hi', 3, 10);
    final files = server(paths);
    // 3.5 is re-recorded: the manifest and single file change, the pack
    // still holds the old take.
    final m = jsonDecode(utf8.decode(files[audioList]!)) as Map;
    final fresh = utf8.encode('new take of 3.5');
    files['hi/03/3.5.opus'] = fresh;
    (m['files'] as Map)['hi/03/3.5.opus'] = [
      fresh.length,
      AudioStore.shortHash(fresh),
    ];
    files[audioList] = utf8.encode(jsonEncode(m));
    final fetch = CountingFetcher(files);
    final store = AudioStore(root: tmp, fetcher: fetch);
    await store.manifest();
    fetch.asked.clear();
    await store.fetchMissing(paths);
    expect(fetch.asked, ['packs/hi/03.pack', 'hi/03/3.5.opus']);
    expect(
      await File('${tmp.path}/v1/hi/03/3.5.opus').readAsString(),
      'new take of 3.5',
    );
  });

  test('a missing or broken pack falls back to single files', () async {
    final paths = chapter('bn', 4, 5);
    final files = server(paths)..remove('packs/bn/04.pack');
    final fetch = CountingFetcher(files);
    final store = AudioStore(root: tmp, fetcher: fetch);
    await store.manifest();
    fetch.asked.clear();
    expect(await store.fetchMissing(paths), 5);
    expect(fetch.asked, ['packs/bn/04.pack', ...paths]);

    // A pack cut off in transit fails its checksum: nothing from it is kept.
    final tmp2 = Directory.systemTemp.createTempSync('packs2');
    addTearDown(() => tmp2.deleteSync(recursive: true));
    final cut = server(paths);
    cut['packs/bn/04.pack'] = cut['packs/bn/04.pack']!.sublist(0, 40);
    final fetch2 = CountingFetcher(cut);
    final store2 = AudioStore(root: tmp2, fetcher: fetch2);
    await store2.manifest();
    fetch2.asked.clear();
    expect(await store2.fetchMissing(paths), 5);
    expect(fetch2.asked, ['packs/bn/04.pack', ...paths]);
  });

  test(
    'without packs on the server, files come one by one as before',
    () async {
      final paths = chapter('en', 5, 4);
      final fetch = CountingFetcher(server(paths, withPacks: false));
      final store = AudioStore(root: tmp, fetcher: fetch);
      await store.manifest();
      fetch.asked.clear();
      await store.fetchMissing(paths);
      expect(fetch.asked, paths);
    },
  );

  test(
    'one missing file of a chapter is fetched alone, not the whole pack',
    () async {
      final paths = chapter('en', 6, 8);
      final fetch = CountingFetcher(server(paths));
      final store = AudioStore(root: tmp, fetcher: fetch);
      await store.manifest();
      for (final p in paths.skip(1)) {
        await store.ensure(p);
      }
      fetch.asked.clear();
      await store.fetchMissing(paths);
      expect(fetch.asked, [paths.first]);
    },
  );

  test('offline during a pack stops quietly, nothing half kept', () async {
    final paths = chapter('en', 7, 6);
    final fetch = CountingFetcher(server(paths));
    final store = AudioStore(root: tmp, fetcher: fetch);
    await store.manifest();
    fetch.offline = true;
    fetch.asked.clear();
    await store.fetchMissing(paths, workers: 2);
    expect(fetch.asked, ['packs/en/07.pack']);
    for (final p in paths) {
      expect(await store.has(p), isFalse);
    }
  });

  test(
    'the file list is asked for at most once a day, not on every open',
    () async {
      final paths = chapter('en', 2, 2);
      final files = server(paths);
      final first = CountingFetcher(files);
      final store = AudioStore(root: tmp, fetcher: first);
      await store.manifest();
      expect(first.asked, [audioList]);

      // Opening the app again the same day: the saved list, no request.
      final second = CountingFetcher(files);
      final again = AudioStore(root: tmp, fetcher: second);
      expect(await again.manifest(), isNotNull);
      expect(second.asked, isEmpty);

      // A day later: asked again (in the background, the saved copy at once).
      File(
        '${tmp.path}/v1/$audioList',
      ).setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 25)));
      final third = CountingFetcher(files);
      final later = AudioStore(root: tmp, fetcher: third);
      expect(await later.manifest(), isNotNull);
      await Future<void>.delayed(Duration.zero);
      expect(third.asked, [audioList]);

      // "Download all" still asks for the newest list straight away.
      final fourth = CountingFetcher(files);
      final refresh = AudioStore(root: tmp, fetcher: fourth);
      await refresh.manifest(refresh: true);
      expect(fourth.asked, [audioList]);
    },
  );
}
