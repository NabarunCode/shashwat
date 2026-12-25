// Re-recorded audio reaches phones that already have the old take (D107,
// Nabarun 25 Dec 2026: "the application will never know"). Only files that
// changed are fetched, saved audio always plays offline, and a phone whose
// file list is from before the upload still gets the new take.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/audio/word_times.dart';
import 'package:shashwat/data/models.dart';

import 'audio_packs_test.dart';
import 'listen_test.dart' show FakeBackend, Settings, verse;
import 'review_fixes_test.dart' show FakeDevice;

/// The server after [changed] were re-recorded.
Map<String, List<int>> rerecorded(List<String> all, Iterable<String> changed) {
  List<int> take(String p) => changed.contains(p)
      ? utf8.encode('NEW audio of $p'.padRight(900))
      : audio(p);
  final groups = <String, List<String>>{};
  for (final p in all) {
    (groups[packKeyOf(p)!] ??= []).add(p);
  }
  final packs = {
    for (final e in groups.entries)
      e.key: buildPack([for (final p in e.value) (p, take(p))]),
  };
  List<Object> entry(List<int> b) => [b.length, AudioStore.shortHash(b)];
  return {
    for (final p in all) p: take(p),
    for (final e in packs.entries) packFile(e.key): e.value,
    audioList: utf8.encode(
      jsonEncode({
        'files': {for (final p in all) p: entry(take(p))},
        'packs': {for (final e in packs.entries) e.key: entry(e.value)},
      }),
    ),
  };
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('refresh'));
  tearDown(() => tmp.deleteSync(recursive: true));

  final all = [...chapter('bn', 1, 20), ...chapter('bn', 2, 20)];
  String saved(String p) => File('${tmp.path}/v1/$p').readAsStringSync();

  /// A phone that downloaded [have] before the re-recording.
  Future<CountingFetcher> phoneWith(List<String> have) async {
    final fetch = CountingFetcher(server(all));
    final store = AudioStore(root: tmp, fetcher: fetch);
    await store.manifest();
    await store.fetchMissing(have, usePacks: false);
    await store.flushIndex();
    fetch.asked.clear();
    return fetch;
  }

  /// The saved list turns a day old, so the next open asks the server.
  void aDayLater() => File('${tmp.path}/v1/$audioList').setLastModifiedSync(
    DateTime.now().subtract(const Duration(days: 1, minutes: 1)),
  );

  ListenController open(
    CountingFetcher fetch, {
    bool wifi = true,
    bool mobile = false,
  }) => ListenController(
    store: AudioStore(
      root: tmp,
      fetcher: fetch,
      retryList: const Duration(milliseconds: 50),
    ),
    backend: FakeBackend(),
    device: FakeDevice(wifi: wifi),
    allowMobileData: () => mobile,
    chapterVerseIds: (_) => const [],
  );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  test('opening the app on Wi-Fi replaces only what changed', () async {
    final fetch = await phoneWith(all);
    final changed = [all[3], all[30]];
    fetch.files.addAll(rerecorded(all, changed));
    aDayLater();
    final c = open(fetch);
    await c.warmUp();
    await settle();
    expect(fetch.asked, unorderedEquals([audioList, ...changed]));
    for (final p in changed) {
      expect(saved(p), startsWith('NEW'), reason: p);
    }
    expect(saved(all[4]), 'audio of ${all[4]}');
    await c.store.flushIndex();
    c.dispose();
    // Nothing left to do the next time.
    fetch.asked.clear();
    final again = open(fetch);
    await again.warmUp();
    await settle();
    expect(fetch.asked, isEmpty);
    again.dispose();
  });

  test('a whole re-recorded chapter comes as one pack', () async {
    final fetch = await phoneWith(all);
    fetch.files.addAll(rerecorded(all, chapter('bn', 1, 20)));
    aDayLater();
    final c = open(fetch);
    await c.warmUp();
    await settle();
    expect(fetch.asked, unorderedEquals([audioList, 'packs/bn/01.pack']));
    expect(saved('bn/01/1.7.opus'), startsWith('NEW'));
    c.dispose();
  });

  test('changed verses that were never saved are not fetched', () async {
    final fetch = await phoneWith([all.first]);
    fetch.files.addAll(rerecorded(all, all));
    aDayLater();
    final c = open(fetch);
    await c.warmUp();
    await settle();
    expect(fetch.asked, unorderedEquals([audioList, all.first]));
    c.dispose();
  });

  test('nothing on mobile data, unless the reader allowed it', () async {
    final fetch = await phoneWith(all);
    fetch.files.addAll(rerecorded(all, [all[3]]));
    aDayLater();
    final c = open(fetch, wifi: false);
    await c.warmUp();
    await settle();
    expect(fetch.asked, [audioList]);
    c.dispose();
    fetch.asked.clear();
    // The list is known now; the next open on allowed data goes on from it.
    final d = open(fetch, wifi: false, mobile: true);
    await d.warmUp();
    await settle();
    expect(fetch.asked, [all[3]]);
    d.dispose();
  });

  test('a Listen tap plays the new take online, also on mobile data, and '
      'the old one offline', () async {
    final fetch = await phoneWith(all);
    fetch.files.addAll(rerecorded(all, [all[3], all[4]]));
    final store = AudioStore(root: tmp, fetcher: fetch);
    await store.manifest(refresh: true);
    expect(
      await (await store.ensure(all[3])).readAsString(),
      startsWith('NEW'),
    );
    fetch.offline = true;
    expect(
      await (await store.ensure(all[4])).readAsString(),
      'audio of ${all[4]}',
    );
    // Back online: the new take.
    fetch.offline = false;
    expect(
      await (await store.ensure(all[4])).readAsString(),
      startsWith('NEW'),
    );
  });

  test('a new take that hangs: the old one plays after 5 seconds', () async {
    final fetch = await phoneWith(all);
    fetch.files.addAll(rerecorded(all, [all[3]]));
    final slow = _Hanging(fetch, all[3]);
    final store = AudioStore(root: tmp, fetcher: slow);
    await store.manifest(refresh: true);
    final sw = Stopwatch()..start();
    final f = await store.ensure(all[3]);
    expect(await f.readAsString(), 'audio of ${all[3]}');
    expect(sw.elapsed, lessThan(const Duration(seconds: 6)));
    // It arrives after all, and is kept for the next time.
    slow.release.complete();
    await settle();
    expect(saved(all[3]), startsWith('NEW'));
  });

  test('offline, replacing stops at the first try and counts nothing '
      'as done', () async {
    final fetch = await phoneWith(all);
    fetch.files.addAll(rerecorded(all, all));
    final store = AudioStore(root: tmp, fetcher: fetch);
    await store.manifest(refresh: true);
    fetch
      ..offline = true
      ..asked.clear();
    expect(await store.fetchMissing(all), 0);
    expect(fetch.asked, hasLength(1));
  });

  test('a list from before the upload: the new take is still accepted, '
      'and the list is asked for once', () async {
    final fetch = await phoneWith(const []);
    fetch.files.addAll(rerecorded(all, all));
    final store = AudioStore(root: tmp, fetcher: fetch);
    await store.manifest(); // yesterday's list, still "fresh"
    expect(fetch.asked, isEmpty);
    final got = await Future.wait([
      for (final p in all.take(3)) store.ensure(p),
    ]);
    for (final f in got) {
      expect(await f.readAsString(), startsWith('NEW'));
    }
    expect(fetch.asked.where((p) => p == audioList), hasLength(1));
  });

  test('a damaged file is still refused', () async {
    final fetch = await phoneWith(const []);
    final store = AudioStore(root: tmp, fetcher: fetch);
    await store.manifest();
    fetch.files[all.first] = utf8.encode('half a fi');
    await expectLater(store.ensure(all.first), throwsA(isA<AudioFetchError>()));
  });

  // D112: codes 45 to 49 keep their list and their files for good. This app
  // has its own list, and a new recording has its own name on the server.
  group('an update from an older app', () {
    final path = all.first;
    final take = utf8.encode('NEW audio of $path'.padRight(900));
    final own = 'bn/01/1.1-${AudioStore.shortHash(take)}.opus';

    /// Both lists on one server; [path] was re-recorded for the new one.
    Map<String, List<int>> bothLists() {
      final old = server(all);
      final list = jsonDecode(utf8.decode(old[audioList]!)) as Map;
      (list['files'] as Map)[path] = [
        take.length,
        AudioStore.shortHash(take),
        1,
      ];
      return {
        ...old,
        oldAudioList: old[audioList]!,
        audioList: utf8.encode(jsonEncode(list)),
        own: take,
      };
    }

    /// The phone as the older app left it: its list, under its name.
    Future<void> older() async {
      await phoneWith([path, all[1]]);
      await File('${tmp.path}/v1/$audioList')
          .rename('${tmp.path}/v1/$oldAudioList');
    }

    test('gets the new recording, and the older one stays there', () async {
      await older();
      final fetch = CountingFetcher(bothLists());
      await open(fetch).warmUp();
      await settle();
      expect(fetch.asked, [audioList, own]);
      expect(saved(path), startsWith('NEW'));
      expect(File('${tmp.path}/v1/$oldAudioList').existsSync(), isFalse);
      // What an older app asks for is exactly what it always was.
      expect(fetch.files[path], audio(path));
    });

    test('on mobile data, Listen on a verse brings its new take', () async {
      await older();
      final fetch = CountingFetcher(bothLists());
      final c = open(fetch, wifi: false);
      await c.warmUp();
      await settle();
      expect(fetch.asked, [audioList]);
      expect(
        (await c.store.ensure(path)).readAsStringSync(),
        startsWith('NEW'),
      );
    });

    test('offline, everything saved still plays', () async {
      await older();
      final fetch = CountingFetcher(bothLists())..offline = true;
      final c = open(fetch);
      await c.warmUp();
      await settle();
      expect((await c.store.ensure(path)).readAsBytesSync(), audio(path));
    });

    test('a chapter pack has its own name too', () async {
      final files = server(all);
      final pack = files.remove(packFile('bn/01'))!;
      final list = jsonDecode(utf8.decode(files[audioList]!)) as Map;
      final hash = AudioStore.shortHash(pack);
      (list['packs'] as Map)['bn/01'] = [pack.length, hash, 1];
      files[audioList] = utf8.encode(jsonEncode(list));
      files['packs/bn/01-$hash.pack'] = pack;
      final fetch = CountingFetcher(files);
      final store = AudioStore(root: tmp, fetcher: fetch);
      await store.manifest();
      expect(await store.fetchPack('bn/01'), 20);
    });
  });

  // The review of code 50: a phone with no list at all must not depend on
  // the new one being there.
  group('a fresh install', () {
    const soon = Duration(milliseconds: 50);
    final path = all.first;
    final take = utf8.encode('NEW audio of $path'.padRight(900));
    final hash = AudioStore.shortHash(take);

    /// The server with only the older list, as codes 45 to 49 see it.
    Map<String, List<int>> onlyOlder() {
      final files = server(all);
      files[oldAudioList] = files.remove(audioList)!;
      return files;
    }

    /// Puts the new list, with [path] recorded again, on the server.
    void newListArrives(Map<String, List<int>> files) {
      final list = jsonDecode(utf8.decode(files[oldAudioList]!)) as Map;
      (list['files'] as Map)[path] = [take.length, hash, 1];
      files[audioList] = utf8.encode(jsonEncode(list));
      files['bn/01/1.1-$hash.opus'] = take;
    }

    test('new list missing: the older one serves, then the new one, '
        'without waiting a day', () async {
      final files = onlyOlder();
      final fetch = CountingFetcher(files);
      final c = open(fetch);
      await c.warmUp();
      expect(fetch.asked, [audioList, oldAudioList]);
      expect((await c.store.ensure(path)).readAsBytesSync(), audio(path));
      // The older list has packs and checksums, so all of Listen works.
      expect(await c.store.fetchPack('bn/02'), 20);

      newListArrives(files);
      await Future<void>.delayed(soon);
      await c.store.manifest();
      await settle();
      expect(saved(path), startsWith('NEW'));
      expect(File('${tmp.path}/v1/$oldAudioList').existsSync(), isFalse);

      // From here on the list is asked for once a day again.
      fetch.asked.clear();
      await c.store.manifest();
      await open(fetch).warmUp();
      expect(fetch.asked, isEmpty);
    });

    test('the next open asks for the new list again', () async {
      final files = onlyOlder();
      await open(CountingFetcher(files)).warmUp();
      newListArrives(files);
      final fetch = CountingFetcher(files);
      final c = open(fetch);
      await c.warmUp();
      await settle();
      expect(fetch.asked, [audioList]);
      expect(
        (await c.store.ensure(path)).readAsStringSync(),
        startsWith('NEW'),
      );
    });

    test('no connection: one try, a clear error, then it works', () async {
      final files = onlyOlder();
      newListArrives(files);
      final fetch = CountingFetcher(files)..offline = true;
      final c = open(fetch);
      await c.warmUp();
      expect(fetch.asked, [audioList]);
      await expectLater(
        c.store.ensure(path),
        throwsA(
          isA<AudioFetchError>().having((e) => e.offline, 'offline', true),
        ),
      );
      fetch.offline = false;
      await Future<void>.delayed(soon);
      expect(await c.store.manifest(), isNotNull);
      expect(
        (await c.store.ensure(path)).readAsStringSync(),
        startsWith('NEW'),
      );
    });

    test('Listen itself plays with the new list missing', () async {
      final backend = FakeBackend();
      final c = ListenController(
        store: AudioStore(root: tmp, fetcher: CountingFetcher(onlyOlder())),
        backend: backend,
        device: FakeDevice(),
        chapterVerseIds: (_) => const [],
      );
      await c.toggle(
        [verse('1.1')],
        lang: ContentLanguage.bn,
        settings: Settings()..sanskritVoice = SanskritVoice.off,
      );
      expect(
        (backend.played!.whereType<FileItem>().single).file.readAsBytesSync(),
        audio(path),
      );
      expect(c.store.manifestFetched, isNotNull);
    });
  });

  test('words light up with the old take and with the new one', () {
    final t = WordTimes.parse(
      '{"bn": {"1.1": [900, 10, 50, 90]}, "bn+": {"1.1": [950, 12, 60, 99]}}',
    );
    expect(t.times('bn', '1.1', 900), [10, 50, 90]);
    expect(t.times('bn', '1.1', 950), [12, 60, 99]);
    expect(t.times('bn', '1.1', 901), isNull);
  });
}

/// Holds back [slow] until [release], as a dead connection would.
class _Hanging implements AudioFetcher {
  _Hanging(this.inner, this.slow);
  final CountingFetcher inner;
  final String slow;
  final release = Completer<void>();
  @override
  Future<List<int>> get(
    String path, {
    void Function(int received)? onBytes,
  }) async {
    if (path == slow) await release.future;
    return inner.get(path);
  }
}
