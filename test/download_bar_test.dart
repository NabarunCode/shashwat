// The "Download all audio" bar (D96, 23 Dec 2026). What is done and what is
// left must be easy to tell apart: at 2% the old bar looked almost full. Each
// colour is measured as it lands on the page, in light and dark.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/device_checks.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/widgets/language_picker.dart';

import 'support/fake_audio.dart';
import 'support/ui_harness.dart';

/// Answers the file list; every audio file stays on its way.
class _Waiting implements AudioFetcher {
  final _list = MapFetcher(serverWithBed());
  @override
  Future<List<int>> get(String path, {void Function(int received)? onBytes}) =>
      path.endsWith('.json')
      ? _list.get(path, onBytes: onBytes)
      : Completer<List<int>>().future;
}

class _OnWifi extends DeviceChecks {
  const _OnWifi();
  @override
  Future<bool> unmetered() async => true;
}

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  setUpAll(loadAppFonts);

  for (final dark in [false, true]) {
    testWidgets('done stands out from the rest, dark: $dark', (t) async {
      final tmp = Directory.systemTemp.createTempSync('bar');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final listen = ListenController(
        store: AudioStore(root: tmp, fetcher: _Waiting()),
        backend: SilentBackend(),
        device: const _OnWifi(),
        chapterVerseIds: (_) => const [],
      );
      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'full', lang: 'en', dark: dark),
        listen: listen,
      );
      await t.tap(find.byType(SettingsButton));
      await t.pumpAndSettle();
      final row = find.byKey(const ValueKey('download-all-audio'));
      Future<void> wait() async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await t.pump(const Duration(milliseconds: 100));
      }

      for (var i = 0; i < 5; i++) {
        await wait();
      }
      await t.ensureVisible(row);
      await t.pump();
      await t.tap(row);
      final bar = find.descendant(
        of: row,
        matching: find.byType(LinearProgressIndicator),
      );
      for (var i = 0; i < 20 && bar.evaluate().isEmpty; i++) {
        await wait();
      }

      final line = t.widget<LinearProgressIndicator>(bar);
      final page = Theme.of(t.element(bar)).scaffoldBackgroundColor;
      // Without its own colours the bar takes the theme's.
      final theme = Theme.of(t.element(bar)).colorScheme;
      final done = Color.alphaBlend(line.color ?? theme.primary, page);
      final rest = Color.alphaBlend(
        line.backgroundColor ?? theme.secondaryContainer,
        page,
      );
      expect(contrast(done, rest), greaterThanOrEqualTo(3));
      // What is left stays quiet: closer to the page than to what is done.
      expect(contrast(rest, page), lessThan(contrast(done, rest)));
      listen.stopDownload();
      await wait();
    });
  }
}
