// Every Settings row is still there (12 Dec 2026). Some rows only appear
// once audio exists: the background sound and its volume (when the server
// has one, D43) and "Delete downloaded audio" (when something is saved).
// The other tests ran without Listen, so those rows were never on screen
// and a Settings reorder was shown to Nabarun without them. Here Listen is
// wired to a fake server with a background sound and one saved file, and
// every row is checked, in the order they appear.
//
// SETTINGS_SHOTS=1 also writes the whole screen to build/settings/.
import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/l10n/app_localizations.dart';
import 'package:shashwat/widgets/language_picker.dart';

import 'support/fake_audio.dart';
import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);
  final shots = Platform.environment['SETTINGS_SHOTS'] == '1';

  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('every Settings row is present, audio on ($lang)', (t) async {
      final listen = (await t.runAsync(() async {
        final tmp = await Directory.systemTemp.createTemp('settings');
        addTearDown(() => tmp.delete(recursive: true));
        final store = AudioStore(
          root: tmp,
          fetcher: MapFetcher(serverWithBed()),
        );
        await store.manifest(refresh: true);
        // One verse already on the phone, so "Delete" shows with its size.
        final saved = File('${tmp.path}/v1/en/02/2.47.opus');
        await saved.create(recursive: true);
        await saved.writeAsBytes(List.filled(3 * 1024 * 1024, 1));
        return ListenController(
          store: store,
          backend: SilentBackend(),
          chapterVerseIds: (_) => const [],
        );
      }))!;
      // Tall enough that the lazy list builds every row.
      final phone = Phone('tall-$lang', const Size(411, 2400), 1.0);
      await startApp(
        t,
        phone,
        readerPrefs(mode: 'full', lang: lang, dark: false),
        listen: listen,
      );
      await t.tap(find.byType(SettingsButton));
      await t.pumpAndSettle();
      // Settings reads the manifest and the space used from disk.
      // Each await on disk needs real time and then a frame, so step until
      // the rows that depend on it appear (or give up after about 3 s).
      for (var i = 0; i < 30; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump();
        if (find.byKey(const ValueKey('delete-audio')).evaluate().isNotEmpty) {
          break;
        }
      }
      await t.pumpAndSettle();

      final l10n = lookupAppLocalizations(Locale(lang));
      final rows = <String, Finder>{
        'language': find.byType(LanguagePicker),
        'view': find.text(l10n.settingsMode),
        'reading path': find.text(l10n.pathLabel),
        'light or dark': find.text(l10n.themeLabel),
        'daily reminder': find.byKey(const ValueKey('reminder-switch')),
        'Sanskrit reading': find.text(l10n.sanskritAudio),
        'background sound': find.text(l10n.bedOn),
        'background volume': find.byType(Slider),
        'download all audio': find.byKey(const ValueKey('download-all-audio')),
        'delete downloaded audio': find.byKey(const ValueKey('delete-audio')),
        'full Sanskrit': find.text(l10n.alwaysFullSanskrit),
        'roman letters': find.text(l10n.showRoman),
        'show tips': find.byKey(const ValueKey('show-tips')),
        'about the texts': find.byKey(const ValueKey('about-texts')),
        'promise line': find.text(l10n.promiseLine),
      };
      for (final e in rows.entries) {
        expect(e.value, findsOneWidget, reason: '${e.key} is missing');
      }
      // The version row reads a once-per-app future, which only completes
      // in the first test of a run, so it is checked there (English).
      if (lang == 'en') {
        expect(find.textContaining('1.1.0'), findsOneWidget, reason: 'version');
      }

      // The approved order (D62, 12 Dec 2026).
      final byTop = rows.entries.toList()
        ..sort(
          (a, b) =>
              t.getTopLeft(a.value).dy.compareTo(t.getTopLeft(b.value).dy),
        );
      expect(byTop.map((e) => e.key).toList(), [
        'language',
        'daily reminder',
        'light or dark',
        'Sanskrit reading',
        'background sound',
        'background volume',
        'download all audio',
        'delete downloaded audio',
        'view',
        'reading path',
        'full Sanskrit',
        'roman letters',
        'show tips',
        'promise line',
        'about the texts',
      ]);

      if (shots) {
        final order = rows.entries.toList()
          ..sort(
            (a, b) =>
                t.getTopLeft(a.value).dy.compareTo(t.getTopLeft(b.value).dy),
          );
        // ignore: avoid_print
        print('ORDER $lang: ${order.map((e) => e.key).join(' > ')}');
        await t.runAsync(() async {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byType(RepaintBoundary).first,
          );
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ImageByteFormat.png);
          final tag = Platform.environment['SETTINGS_TAG'] ?? 'now';
          final out = File('build/settings/$tag-$lang.png');
          await out.create(recursive: true);
          await out.writeAsBytes(bytes!.buffer.asUint8List());
        });
      }
    });
  }
}
