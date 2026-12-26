// Bug fixes from the 18 Dec 2026 code review (Claude Duet), approved by
// Nabarun on 19 Dec as "group 1": reminder tap opens its verse (H2), Simple
// view counts a read after 8 s (H3), chapter audio only on Wi-Fi (H6), a
// tap while loading stops (M4), the reminder follows the phone's language
// (M6), a new day drops yesterday's steps (M7), the wheel names the
// reader's chapter (M8), Download all stops off Wi-Fi (L12).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/device_checks.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/daily_verses.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/reminder/reminder.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/state/app_state.dart';

import 'audio_packs_test.dart' as packs;
import 'support/ui_harness.dart';

class FakeDevice extends DeviceChecks {
  FakeDevice({this.wifi = true});
  bool wifi;
  int asked = 0;
  @override
  Future<bool> unmetered() async {
    asked++;
    return wifi;
  }

  @override
  Future<double> mediaVolume() async => 1;
}

class SlowFetcher implements AudioFetcher {
  SlowFetcher(this.files, {this.delay = Duration.zero, this.onGet});
  final Map<String, List<int>> files;
  final Duration delay;
  final void Function(String path)? onGet;
  final asked = <String>[];
  @override
  Future<List<int>> get(
    String path, {
    void Function(int received)? onBytes,
  }) async {
    asked.add(path);
    onGet?.call(path);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final f = files[path];
    if (f == null) throw AudioFetchError('404', notFound: true);
    return f;
  }
}

class NoBackend implements AudioBackend {
  @override
  Future<void> play(List<QueueItem> items, void Function(int) onItem) async {
    for (var i = 0; i < items.length; i++) {
      onItem(i);
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }

  @override
  Future<void> stop() async {}
  @override
  set onExternalChange(void Function(bool playing)? callback) {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Future<void> startBed(File file, double volume) async {}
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
  bool bedOn = false;
  @override
  double bedVolume = 1;
}

/// Single files only (no packs), chapter 2 verses 1 to [n], both sets.
Map<String, List<int>> server(int n) {
  final files = <String, List<int>>{
    for (var v = 1; v <= n; v++) ...{
      'sa-spoken/02/2.$v.opus': utf8.encode('sa 2.$v'),
      'en/02/2.$v.opus': utf8.encode('en 2.$v'),
    },
  };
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

Verse verse(String id) => Verse.fromJson({
  'id': id,
  'chapter': int.parse(id.split('.').first),
  'verse': int.parse(id.split('.').last),
});

class FakeReminders implements ReminderPlatform {
  final payloads = <int, String?>{};
  void Function(String payload)? tap;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> schedule(
    int id,
    DateTime at, {
    required String title,
    required String body,
    required String action,
    required String channel,
    String? payload,
  }) async => payloads[id] = payload;
  @override
  set onTap(void Function(String payload)? callback) => tap = callback;
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('fixes'));
  tearDown(() => tmp.deleteSync(recursive: true));

  group('reminder (H2, M6)', () {
    test('the language follows the phone when none is chosen', () {
      expect(phoneLanguage(const [Locale('bn', 'IN')]), ContentLanguage.bn);
      expect(
        phoneLanguage(const [Locale('fr'), Locale('hi')]),
        ContentLanguage.hi,
      );
      expect(phoneLanguage(const [Locale('fr')]), ContentLanguage.en);
    });

    test('each reminder carries its verse, and a tap opens it', () async {
      SharedPreferences.setMockInitialValues({
        'first_launch': '2026-12-01',
        'reminder_on': true,
        'language': 'en',
      });
      final state = AppState(
        await SharedPreferences.getInstance(),
        clock: () => DateTime(2026, 12, 13, 9),
      );
      final fake = FakeReminders();
      final c = ReminderController(
        state: state,
        library: realLibrary,
        platform: fake,
      );
      c.start();
      await c.sync();
      final when = reminderTimes(state.now, state.reminderMinutes).first;
      expect(fake.payloads[7001], realLibrary.today(when).id);
      fake.tap!('2.47');
      expect(state.lastVerseId, '2.47');
      expect(state.reminderVerse, '2.47');
      expect(state.reminderTaps, 1);
      // A payload that is not a verse is ignored.
      fake.tap!('nonsense');
      expect(state.reminderTaps, 1);
      c.dispose();
    });

    testWidgets('Simple view: a tap opens the reminder\'s verse', (t) async {
      final state = await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'simple', lang: 'en', dark: false),
      );
      state.openFromReminder('6.5');
      await t.pumpAndSettle();
      expect(find.text('6.5'), findsWidgets);
    });

    testWidgets('Full view: Daily verse goes back to the reminder\'s verse, '
        'even after stepping away', (t) async {
      final state = await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'full', lang: 'en', dark: false),
      );
      String shown() =>
          (t.widget(find.byType(TodayVerseCard)) as TodayVerseCard).verse.id;
      final today = shown();
      await t.tap(find.byTooltip('Next'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Next'));
      await t.pumpAndSettle();
      expect(shown(), isNot(today));
      state.openFromReminder(today);
      await t.pumpAndSettle();
      expect(shown(), today);
      // Tomorrow's reminder verse (one ahead in the list) works too.
      final next =
          dailyVerseIds[(dailyVerseIds.indexOf(today) + 1) %
              dailyVerseIds.length];
      state.openFromReminder(next);
      await t.pumpAndSettle();
      expect(shown(), next);
    });
  });

  testWidgets('Simple view counts a verse read after 8 s on it (H3)', (
    t,
  ) async {
    final state = await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'simple', lang: 'en', dark: false),
    );
    // The harness's reader was last at 2.47.
    expect(state.readVerses.contains('2.47'), isFalse);
    await t.pump(const Duration(seconds: 7));
    expect(state.readVerses.contains('2.47'), isFalse);
    await t.pump(const Duration(seconds: 2));
    expect(state.readVerses.contains('2.47'), isTrue);
  });

  testWidgets('the wheel names the chapter being read, not the daily '
      'verse\'s (M8)', (t) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
      'last_verse': '7.1',
    });
    final name = realLibrary.chapter(7)!.displayName(ContentLanguage.en);
    await t.scrollUntilVisible(
      find.textContaining('Now: $name', findRichText: true),
      200,
      // The page's own scroll; the pages themselves swipe sideways.
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(
      find.textContaining('Now: $name', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a new day drops yesterday\'s steps (M7)', (t) async {
    var now = DateTime(2026, 12, 13, 9);
    final state = await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
      clock: () => now,
    );
    String shown() =>
        (t.widget(find.byType(TodayVerseCard)) as TodayVerseCard).verse.id;
    await t.tap(find.byTooltip('Next'));
    await t.pumpAndSettle();
    now = DateTime(2026, 12, 14, 7);
    state.refreshIfNewDay();
    await t.pumpAndSettle();
    expect(shown(), realLibrary.today(now).id);
  });

  group('Listen downloads', () {
    ListenController controller(
      AudioFetcher fetch,
      FakeDevice device, {
      int verses = 10,
    }) => ListenController(
      store: AudioStore(root: tmp, fetcher: fetch),
      backend: NoBackend(),
      device: device,
      chapterVerseIds: (_) => [for (var v = 1; v <= verses; v++) '2.$v'],
    );

    Future<void> listenTo(ListenController c, String id) =>
        c.toggle([verse(id)], lang: ContentLanguage.en, settings: Settings());

    test(
      'on Wi-Fi a tap fetches the whole chapter in the background',
      () async {
        final fetch = SlowFetcher(server(10));
        final c = controller(fetch, FakeDevice());
        await listenTo(c, '2.3');
        Set<String> verses() => {
          for (final p in fetch.asked)
            if (p.endsWith('.opus')) p.split('/').last,
        };
        // Real time, and a busy CI machine is slow: wait for the result, not
        // for a fixed moment.
        final limit = Stopwatch()..start();
        while (verses().length < 10 && limit.elapsed.inSeconds < 10) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(verses().length, 10);
      },
    );

    test('on mobile data only the next 3 verses (H6)', () async {
      final fetch = SlowFetcher(server(10));
      final c = controller(fetch, FakeDevice(wifi: false));
      await listenTo(c, '2.3');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final verses = {
        for (final p in fetch.asked)
          if (p.endsWith('.opus')) p.split('/').last,
      };
      expect(verses, {'2.3.opus', '2.4.opus', '2.5.opus', '2.6.opus'});
    });

    // Found 23 Dec: with chapter packs (D74) on the server, the next 3
    // verses came as both whole chapter packs, about 1.5 MB.
    test('on mobile data no chapter pack either (H6, D74)', () async {
      final ids = [for (var v = 1; v <= 30; v++) '2.$v'];
      final fetch = SlowFetcher(
        packs.server([
          for (final id in ids) ...[
            verseFile('sa-spoken', id),
            verseFile('en', id),
          ],
        ]),
      );
      final c = controller(fetch, FakeDevice(wifi: false), verses: 30);
      await listenTo(c, '2.3');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(fetch.asked.where((p) => p.startsWith('packs/')), isEmpty);
      expect(
        {
          for (final p in fetch.asked)
            if (p.endsWith('.opus')) p.split('/').last,
        },
        {'2.3.opus', '2.4.opus', '2.5.opus', '2.6.opus'},
      );
    });

    test('a tap while "Getting audio" stops it (M4)', () async {
      final fetch = SlowFetcher(
        server(3),
        delay: const Duration(milliseconds: 300),
      );
      final c = controller(fetch, FakeDevice(), verses: 3);
      final first = listenTo(c, '2.1');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(c.status, ListenStatus.loading);
      await listenTo(c, '2.1');
      expect(c.status, ListenStatus.idle);
      await first;
      expect(c.status, ListenStatus.idle);
    });

    test('"Download all" fetches nothing more when Wi-Fi goes, and waits for '
        'it (L12, D115)', () async {
      final device = FakeDevice();
      late final SlowFetcher fetch;
      fetch = SlowFetcher(
        server(10),
        onGet: (p) {
          // Wi-Fi drops after the fourth file.
          if (fetch.asked.where((x) => x.endsWith('.opus')).length >= 4) {
            device.wifi = false;
          }
        },
      );
      final c = controller(fetch, device);
      await c.store.manifest();
      final ids = [for (var v = 1; v <= 10; v++) '2.$v'];
      final run = c.downloadAll(ids, ContentLanguage.en, SanskritVoice.spoken);
      for (var i = 0; i < 100 && c.downloadWait == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(c.downloadWait, DownloadWait.wifi);
      final files = fetch.asked.where((p) => p.endsWith('.opus')).length;
      expect(files, lessThan(20));
      expect(c.downloadProgress, files / 20);
      c.stopDownload();
      expect(await run, isTrue);
      expect(c.downloadProgress, isNull);
    });
  });
}
