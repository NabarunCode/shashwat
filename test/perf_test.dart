// Speed guard (perf audit, 11 Dec 2026). Each test here failed before the
// fix it guards:
// - a star tap, a verse marked read or Listen starting rebuilt the whole
//   app (Simple 1,031 widgets, Full 2,256), because every change built a
//   new ThemeData and every screen followed the verse library through
//   AppState;
// - Simple's Next rebuilt both verses on screen in the middle of the slide
//   (650 widgets in one frame), and the full-bleed picture (D63) ran a
//   layer and four fades on every frame of a slide (18 Dec 2026);
// - "Download all audio" rewrote the whole audio index after every file
//   (about 3,500 writes, some 590 MB in total).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/theme.dart';
import 'package:shashwat/widgets/bleed.dart';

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

  // 18 Dec 2026: Previous/Next felt slower after the full-bleed picture.
  testWidgets('Simple Next never rebuilds the verses mid-slide', (t) async {
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'simple', lang: 'en', dark: true),
    );
    final built = <String>[];
    debugOnRebuildDirtyWidget = (e, _) {
      final name = e.widget.runtimeType.toString();
      if (name == '_SimpleVersePage') built.add(name);
    };
    try {
      await t.tap(find.byTooltip('Next').last);
      // The slide, up to just before it rests (the rest tells every other
      // screen what changed, which may rebuild more).
      for (var f = 0; f < 18; f++) {
        await t.pump(const Duration(milliseconds: 16));
      }
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    // The verse sliding in, plus one update of the verse on screen as the
    // slide starts. Before 18 Dec the landing rebuilt both again: 4.
    expect(built.length, lessThanOrEqualTo(2), reason: '$built');
    await t.pumpAndSettle();
  });

  testWidgets('a slide or scroll never redraws the picture fades', (t) async {
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'simple', lang: 'en', dark: true),
      pixelRatio: 2.625,
    );
    // Let the pictures decode, as they do on a phone.
    for (var i = 0; i < 4; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await t.pump(const Duration(milliseconds: 16));
    }
    var start = Bleed.debugBakes;
    expect(start, greaterThan(0), reason: 'no picture was drawn');
    await t.tap(find.byTooltip('Next').last);
    for (var f = 0; f < 30; f++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    // A few bakes (the verse sliding in when first seen and once it rests,
    // a neighbour made ready), never one per frame: the page shrinks a
    // little mid-slide, and baking each size gave 39.
    expect(Bleed.debugBakes - start, lessThanOrEqualTo(3));
    await t.pumpAndSettle();
    // Scrolling the verse moves and fades the picture: no new bake.
    start = Bleed.debugBakes;
    await t.dragFrom(const Offset(200, 520), const Offset(0, -150));
    for (var f = 0; f < 10; f++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(Bleed.debugBakes - start, 0);
    await t.pumpAndSettle();
  });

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
