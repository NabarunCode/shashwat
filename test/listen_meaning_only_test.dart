// D104 (25 Dec 2026): Settings > Sanskrit reading > "Off, meaning only".
// Asks what is heard, what is fetched and what the reader is told; Spoken
// and Chanted must stay as they were.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show ChoiceChip, Locale, Size, Text, ValueKey;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/device_checks.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/l10n/app_localizations.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/language_picker.dart';

import 'listen_test.dart'
    show FakeBackend, FakeFetcher, Settings, serverFiles, verse;
import 'support/fake_audio.dart';
import 'support/ui_harness.dart';

class _Wifi extends DeviceChecks {
  const _Wifi();
  @override
  Future<bool> unmetered() async => true;
  @override
  Future<double> mediaVolume() async => 1;
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('meaning'));
  tearDown(() async {
    // Background downloads may still be writing.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  final ids = ['2.70', '2.71', '2.72'];
  Map<String, List<int>> server(String lang) => serverFiles([
    for (final id in ids) ...[
      verseFile('sa-spoken', id),
      verseFile('sa-chant', id),
      verseFile(lang, id),
    ],
  ]);

  ({ListenController listen, FakeBackend backend, FakeFetcher fetch}) make({
    String lang = 'en',
    Duration delay = Duration.zero,
  }) {
    final backend = FakeBackend();
    final fetch = FakeFetcher(server(lang), delay: delay);
    final listen = ListenController(
      store: AudioStore(root: tmp, fetcher: fetch),
      backend: backend,
      chapterVerseIds: (_) => ids,
      device: const _Wifi(),
    );
    return (listen: listen, backend: backend, fetch: fetch);
  }

  Settings off() => Settings()
    ..bedOn = false
    ..sanskritVoice = SanskritVoice.off;
  bool sanskrit(String p) => p.contains('sa-');

  /// What was played, as `en 2.70` or the length of a pause.
  List<String> heard(FakeBackend b) => [
    for (final i in b.played ?? const <QueueItem>[])
      switch (i) {
        FileItem(:final file, :final verseId) =>
          '${file.parent.parent.uri.pathSegments.lastWhere((s) => s.isNotEmpty)} $verseId',
        PauseItem(:final duration) => '${duration.inMilliseconds}',
      },
  ];

  for (final lang in ContentLanguage.values) {
    test('a passage reads only its meanings (${lang.name})', () async {
      final (:listen, :backend, :fetch) = make(lang: lang.name);
      final notes = <ListenNote>[];
      final read = <String>[];
      await listen.toggle(
        [for (final id in ids) verse(id)],
        lang: lang,
        settings: off(),
        onNote: notes.add,
        onListened: (g) => read.addAll(g.map((v) => v.id)),
      );
      expect(heard(backend), [
        '${lang.name} 2.70',
        '500',
        '${lang.name} 2.71',
        '500',
        '${lang.name} 2.72',
      ]);
      // No Sanskrit is fetched, also not in the background, and nothing is
      // reported missing.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(fetch.asked.where(sanskrit), isEmpty);
      expect(notes, isEmpty);
      expect(read, ids);
    });
  }

  Future<List<String>> playOn(SanskritVoice voice) async {
    final (:listen, :backend, fetch: _) = make();
    final pages = [
      for (final id in ids) [verse(id)],
    ];
    Duration? left;
    listen.addListener(() => left ??= listen.sessionLeft);
    await listen.toggle(
      pages.first,
      lang: ContentLanguage.en,
      settings: off()..sanskritVoice = voice,
      turn: (from, by, {look = false}) {
        final at = pages.indexWhere((p) => p.first.id == from.first.id) + by;
        return at < 0 || at >= pages.length ? null : pages[at];
      },
      playOn: const PlayOn(),
    );
    // Two verses still to come: 1 s of pause each, or 1.5 s with Sanskrit.
    expect(left!.inSeconds, voice == SanskritVoice.off ? 2 : 3);
    return heard(backend);
  }

  test(
    'playing on, a breath between two meanings, none at the start',
    () async {
      expect(await playOn(SanskritVoice.off), [
        'en 2.70',
        '1000',
        'en 2.71',
        '1000',
        'en 2.72',
      ]);
    },
  );

  test('playing on with the Sanskrit is as before', () async {
    expect(await playOn(SanskritVoice.spoken), [
      for (final id in ids) ...['sa-spoken $id', '500', 'en $id'],
    ]);
  });

  test('Download all and its size leave the Sanskrit out', () async {
    final (:listen, backend: _, :fetch) = make();
    final both = await listen.downloadSize(
      ids,
      ContentLanguage.en,
      SanskritVoice.spoken,
    );
    final one = await listen.downloadSize(
      ids,
      ContentLanguage.en,
      SanskritVoice.off,
    );
    expect(
      one,
      [for (final id in ids) fetch.files[verseFile('en', id)]!.length]
          .reduce((a, b) => a + b),
    );
    expect(one, lessThan(both!));
    await listen.downloadAll(ids, ContentLanguage.en, SanskritVoice.off);
    expect(listen.downloadMissing, 0);
    expect(fetch.asked.where((p) => p.startsWith('en/')).length, ids.length);
    expect(fetch.asked.where(sanskrit), isEmpty);
  });

  test(
    'switched off during Download all: no more Sanskrit is fetched',
    () async {
      final (:listen, backend: _, :fetch) = make(
        delay: const Duration(milliseconds: 30),
      );
      final first = listen.downloadAll(
        ids,
        ContentLanguage.en,
        SanskritVoice.spoken,
      );
      while (!fetch.asked.any(sanskrit)) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(await listen.sanskritChanged(), isTrue);
      final before = fetch.asked.where(sanskrit).length;
      await Future.wait([
        first,
        listen.downloadAll(ids, ContentLanguage.en, SanskritVoice.off),
      ]);
      expect(fetch.asked.where(sanskrit).length, before);
      expect(before, lessThan(ids.length));
      expect(listen.downloadMissing, 0);
      expect(listen.downloadProgress, isNull);
    },
  );

  test('switched off while Listen fetches ahead: that stops too', () async {
    final (:listen, backend: _, :fetch) = make(
      delay: const Duration(milliseconds: 30),
    );
    unawaited(
      listen.toggle(
        [verse('2.70')],
        lang: ContentLanguage.en,
        settings: off()..sanskritVoice = SanskritVoice.spoken,
      ),
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(await listen.sanskritChanged(), isFalse);
    expect(listen.status, ListenStatus.idle);
    final before = fetch.asked.length;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    // At most what the two workers had already begun.
    expect(fetch.asked.length - before, lessThanOrEqualTo(2));
  });

  test('the choice is kept, and Spoken stays the default', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(AppState(prefs).sanskritVoice, SanskritVoice.spoken);
    AppState(prefs).sanskritVoice = SanskritVoice.off;
    expect(AppState(prefs).sanskritVoice, SanskritVoice.off);
  });

  setUpAll(loadAppFonts);
  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('Settings: the third choice, and the download line follows '
        '($lang)', (t) async {
      final listen = (await t.runAsync(() async {
        final store = AudioStore(
          root: Directory('${tmp.path}/ui'),
          fetcher: MapFetcher(server(lang)),
        );
        await store.manifest(refresh: true);
        return ListenController(
          store: store,
          backend: SilentBackend(),
          chapterVerseIds: (_) => const [],
        );
      }))!;
      await startApp(
        t,
        Phone('off-$lang', const Size(411, 2400), 1.0),
        readerPrefs(mode: 'full', lang: lang, dark: false),
        listen: listen,
      );
      await t.tap(find.byType(SettingsButton));
      await t.pumpAndSettle();
      final l10n = lookupAppLocalizations(Locale(lang));
      final chip = find.widgetWithText(ChoiceChip, l10n.sanskritOff);
      expect(t.widget<ChoiceChip>(chip).selected, isFalse);
      await t.tap(chip);
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(t.widget<ChoiceChip>(chip).selected, isTrue);
      expect(t.takeException(), isNull);
      // "English, about ...", without "+ Sanskrit".
      final name = languageNames[ContentLanguage.values.byName(lang)]!;
      final info = t
          .widget<Text>(find.byKey(const ValueKey('download-all-info')))
          .data!;
      expect(
        info,
        startsWith(l10n.downloadAllSizeMeaning(name, '').trimRight()),
      );
    });
  }
}
