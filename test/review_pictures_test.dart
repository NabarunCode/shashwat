// D80 (19 Dec 2026): the review items Nabarun approved on pictures. Download
// all shows its size and can Pause, Resume and Stop; mobile data can be
// allowed in Settings > Advanced, with a one-time note when a tap fetched
// only a few verses; chapter pages say "69 of 72 verses" on the Wisdom path.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/screens/read_screen.dart';
import 'package:shashwat/state/scope.dart';

import 'review_fixes_test.dart'
    show FakeDevice, NoBackend, Settings, SlowFetcher, server, verse;
import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('pictures'));
  tearDown(() => tmp.deleteSync(recursive: true));

  ListenController controller(
    AudioFetcher fetch,
    FakeDevice device, {
    bool mobile = false,
    int verses = 10,
  }) => ListenController(
    store: AudioStore(root: tmp, fetcher: fetch),
    backend: NoBackend(),
    device: device,
    allowMobileData: () => mobile,
    chapterVerseIds: (_) => [for (var v = 1; v <= verses; v++) '2.$v'],
  );

  final ids = [for (var v = 1; v <= 10; v++) '2.$v'];

  Set<String> opus(SlowFetcher f) => {
    for (final p in f.asked)
      if (p.endsWith('.opus')) p,
  };

  group('Listen on mobile data', () {
    test('allowed: a tap fetches the whole chapter, no note', () async {
      final fetch = SlowFetcher(server(10));
      final c = controller(fetch, FakeDevice(wifi: false), mobile: true);
      final notes = <ListenNote>[];
      await c.toggle(
        [verse('2.3')],
        lang: ContentLanguage.en,
        settings: Settings(),
        onNote: notes.add,
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(opus(fetch).length, 20);
      expect(notes, isNot(contains(ListenNote.mobileData)));
    });

    test('not allowed: next 3 verses and the mobile-data note', () async {
      final fetch = SlowFetcher(server(10));
      final c = controller(fetch, FakeDevice(wifi: false));
      final notes = <ListenNote>[];
      await c.toggle(
        [verse('2.3')],
        lang: ContentLanguage.en,
        settings: Settings(),
        onNote: notes.add,
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(opus(fetch).length, 8);
      expect(notes, contains(ListenNote.mobileData));
    });

    test(
      'a tap on Download all allows mobile data and starts (D113)',
      () async {
        var allowed = false;
        final fetch = SlowFetcher(server(10));
        final c = ListenController(
          store: AudioStore(root: tmp, fetcher: fetch),
          backend: NoBackend(),
          device: FakeDevice(wifi: false),
          allowMobileData: () => allowed,
          chapterVerseIds: (_) => const [],
        );
        expect(
          await c.downloadAll(
            ids,
            ContentLanguage.en,
            SanskritVoice.spoken,
            onMobileData: () => allowed = true,
          ),
          isTrue,
        );
        expect(allowed, isTrue);
        expect(opus(fetch).length, 20);
        expect(c.downloadMissing, 0);
      },
    );

    test('offline, a tap on Download all changes nothing', () async {
      var allowed = false;
      final c = controller(SlowFetcher(const {}), FakeDevice(wifi: false));
      expect(
        await c.downloadAll(
          ids,
          ContentLanguage.en,
          SanskritVoice.spoken,
          onMobileData: () => allowed = true,
        ),
        isFalse,
      );
      expect(allowed, isFalse);
      expect(c.downloadProgress, isNull);
    });

    test('Download all runs on mobile data only when allowed', () async {
      final off = controller(SlowFetcher(server(10)), FakeDevice(wifi: false));
      expect(
        await off.downloadAll(ids, ContentLanguage.en, SanskritVoice.spoken),
        isFalse,
      );
      final fetch = SlowFetcher(server(10));
      final on = controller(fetch, FakeDevice(wifi: false), mobile: true);
      expect(
        await on.downloadAll(ids, ContentLanguage.en, SanskritVoice.spoken),
        isTrue,
      );
      expect(opus(fetch).length, 20);
      expect(on.downloadMissing, 0);
    });
  });

  group('Download all', () {
    test('size comes from the file list', () async {
      final files = server(10);
      final c = controller(SlowFetcher(files), FakeDevice());
      final want = [
        for (final e in files.entries)
          if (e.key.endsWith('.opus')) e.value.length,
      ].fold<int>(0, (a, b) => a + b);
      expect(
        await c.downloadSize(ids, ContentLanguage.en, SanskritVoice.spoken),
        want,
      );
    });

    test(
      'Pause keeps the place, Resume finishes, nothing counted missing',
      () async {
        late final ListenController c;
        late final SlowFetcher fetch;
        var paused = false;
        fetch = SlowFetcher(
          server(10),
          onGet: (_) {
            if (!paused && opus(fetch).length == 6) {
              paused = true;
              c.stopDownload(pause: true);
            }
          },
        );
        c = controller(fetch, FakeDevice());
        await c.downloadAll(ids, ContentLanguage.en, SanskritVoice.spoken);
        expect(c.downloadProgress, isNull);
        expect(c.pausedAt, isNotNull);
        expect(c.downloadMissing, isNull);
        final before = opus(fetch).length;
        expect(before, lessThan(20));
        await c.downloadAll(ids, ContentLanguage.en, SanskritVoice.spoken);
        expect(c.pausedAt, isNull);
        expect(c.downloadMissing, 0);
        // Files already on the phone are not fetched again.
        expect(fetch.asked.where((p) => p.endsWith('.opus')).length, 20);
      },
    );

    test('Stop then Download all again: one run owns the bar', () async {
      // Pre-launch review (22 Dec 2026): a Stop lets the old loop finish its
      // file; a new run started meanwhile must not be cleared by it, and the
      // old loop must not go on fetching.
      late final ListenController c;
      late final SlowFetcher fetch;
      Future<bool>? second;
      fetch = SlowFetcher(
        server(10),
        delay: const Duration(milliseconds: 5),
        onGet: (_) {
          if (second == null && opus(fetch).length == 4) {
            c.stopDownload();
            second = c.downloadAll(
              ids,
              ContentLanguage.en,
              SanskritVoice.spoken,
            );
          }
        },
      );
      c = controller(fetch, FakeDevice());
      final first = c.downloadAll(
        ids,
        ContentLanguage.en,
        SanskritVoice.spoken,
      );
      await first;
      // The old run ended, the new one is still going: its bar stays.
      expect(second, isNotNull);
      expect(c.downloadProgress, isNotNull);
      expect(await second!, isTrue);
      expect(c.downloadProgress, isNull);
      expect(c.downloadMissing, 0);
      // Every file fetched once, never twice by two loops.
      final asked = fetch.asked.where((p) => p.endsWith('.opus')).toList();
      expect(asked.length, asked.toSet().length);
      expect(asked.toSet().length, 20);
    });

    test('Pause then Resume at once starts the new run', () async {
      late final ListenController c;
      late final SlowFetcher fetch;
      Future<bool>? resumed;
      fetch = SlowFetcher(
        server(10),
        delay: const Duration(milliseconds: 5),
        onGet: (_) {
          if (resumed == null && opus(fetch).length == 4) {
            c.stopDownload(pause: true);
            resumed = c.downloadAll(
              ids,
              ContentLanguage.en,
              SanskritVoice.spoken,
            );
          }
        },
      );
      c = controller(fetch, FakeDevice());
      await c.downloadAll(ids, ContentLanguage.en, SanskritVoice.spoken);
      expect(await resumed!, isTrue);
      expect(c.pausedAt, isNull);
      expect(c.downloadProgress, isNull);
      expect(c.downloadMissing, 0);
    });

    test('Stop clears the place; files stay', () async {
      late final ListenController c;
      late final SlowFetcher fetch;
      fetch = SlowFetcher(
        server(10),
        onGet: (_) {
          if (opus(fetch).length == 4) c.stopDownload();
        },
      );
      c = controller(fetch, FakeDevice());
      await c.downloadAll(ids, ContentLanguage.en, SanskritVoice.spoken);
      expect(c.downloadProgress, isNull);
      expect(c.pausedAt, isNull);
      expect(c.downloadMissing, isNull);
      expect(await c.usedBytes(), greaterThan(0));
    });
  });

  testWidgets('Wisdom path chapter page says "69 of 72 verses" (M11)', (
    t,
  ) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
      'reading_path': 'wisdom',
    });
    final ctx = t.element(find.byType(Scaffold).first);
    final library = AppScope.library(ctx);
    final chapter = library.chapter(2)!;
    final shown = library.inChapter(2, wisdomOnly: true).length;
    expect(shown, lessThan(72));
    Navigator.of(
      ctx,
    ).push(MaterialPageRoute(builder: (_) => ChapterScreen(chapter: chapter)));
    await t.pumpAndSettle();
    expect(find.textContaining('$shown of 72 verses'), findsWidgets);
  });
}
