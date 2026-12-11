// Speed guard (perf audit, 11 Dec 2026). Each test here failed before the
// fix it guards:
// - a star tap, a verse marked read or Listen starting rebuilt the whole
//   app (Simple 1,031 widgets, Full 2,256), because every change built a
//   new ThemeData and every screen followed the verse library through
//   AppState;
// - "Download all audio" rewrote the whole audio index after every file
//   (about 3,500 writes, some 590 MB in total).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/theme.dart';

import 'listen_test.dart' show FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

/// Widgets rebuilt by [act] until the app settles.
Future<int> _rebuilds(WidgetTester t, void Function() act) async {
  var n = 0;
  debugOnRebuildDirtyWidget = (_, _) => n++;
  try {
    act();
    await t.pumpAndSettle();
  } finally {
    debugOnRebuildDirtyWidget = null;
  }
  return n;
}

void main() {
  setUpAll(loadAppFonts);

  test('the same language and mode give the very same theme', () {
    for (final lang in ContentLanguage.values) {
      for (final dark in [true, false]) {
        expect(
          identical(buildTheme(lang, dark: dark), buildTheme(lang, dark: dark)),
          isTrue,
        );
      }
    }
  });

  // Budgets sit well under the old whole-app counts and a little over
  // today's (Simple 513, Full 1,197), so a return of the old bug fails.
  for (final (mode, budget) in [('simple', 650), ('full', 1500)]) {
    testWidgets('$mode view: small changes do not rebuild the whole app', (
      t,
    ) async {
      final s = await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: mode, lang: 'en', dark: false),
      );
      final cost = {
        'star': await _rebuilds(t, () => s.toggleFavourite('2.47')),
        'marked read': await _rebuilds(t, () => s.markRead('2.48')),
        // Every hint is seen: Listen starting changes nothing on screen.
        'Listen starts': await _rebuilds(t, () => s.listening = true),
        'Listen stops': await _rebuilds(t, () => s.listening = false),
      };
      expect(cost['Listen starts'], 0, reason: '$cost');
      expect(cost['Listen stops'], 0, reason: '$cost');
      for (final e in cost.entries) {
        expect(e.value, lessThanOrEqualTo(budget), reason: '$cost');
      }
    });
  }

  test('downloads that finish together share one index write', () async {
    final tmp = Directory.systemTemp.createTempSync('perf-index');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final paths = [for (var v = 1; v <= 60; v++) 'en/02/2.$v.opus'];
    final store = AudioStore(
      root: tmp,
      fetcher: FakeFetcher(serverFiles(paths)),
      indexSaveDelay: const Duration(milliseconds: 200),
    );
    await store.manifest();
    await store.fetchMissing(paths, workers: 2);
    await store.flushIndex();
    expect(store.indexWrites, lessThan(5));
    // Nothing is lost: a fresh store on the same folder has every file.
    final again = AudioStore(root: tmp, fetcher: FakeFetcher({}));
    await again.manifest();
    for (final p in paths) {
      expect(await again.has(p), isTrue, reason: p);
    }
  });
}
