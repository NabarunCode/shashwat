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
//   (about 3,500 writes, some 590 MB in total);
// - every slide threw away the verse on screen and built it again, as it
//   started and again as it landed, and the new copy's bottom fade came a
//   frame late: half a line blinked as each verse landed (19 Dec 2026);
// - the Full verse screen rebuilt both verses in flight halfway through
//   each slide (about 900 widgets in one frame).
// - laying a verse over the last one (D81, 19 Dec 2026) first drew both
//   verses' pictures across the whole screen: 38% more drawing per frame.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/theme.dart';
import 'package:shashwat/widgets/bleed.dart';
import 'package:shashwat/widgets/scroll_fade.dart';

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

/// Opens verse 1.1 on the Full verse screen, from the Read tab.
Future<void> _openFullVerse(WidgetTester t) async {
  await t.tap(find.text('Read').last);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('chapter-1')));
  await t.pumpAndSettle();
  await t.tap(find.textContaining('1.1').first);
  await t.pumpAndSettle();
}

/// The screen's pixels inside [r], as RGBA bytes.
Future<List<int>> _pixels(WidgetTester t, Rect r) async {
  final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
  return (await t.runAsync(() async {
    final image = await layer.toImage(r);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return bytes!.buffer.asUint8List().toList();
  }))!;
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

  // Tablets too, held either way (D109).
  for (final phone in [Phone.normal, Phone.tablet10, Phone.wide10]) {
    testWidgets(
      'a slide or scroll never redraws the picture fades: ${phone.name}',
      (t) async {
        await startApp(
          t,
          phone,
          readerPrefs(mode: 'simple', lang: 'en', dark: true),
          pixelRatio: phone == Phone.normal ? 2.625 : 2,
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
        await t.dragFrom(
          Offset(phone.size.width * 0.75, phone.size.height * 0.62),
          const Offset(0, -150),
        );
        for (var f = 0; f < 10; f++) {
          await t.pump(const Duration(milliseconds: 16));
        }
        expect(Bleed.debugBakes - start, 0);
        await t.pumpAndSettle();
      },
    );
  }

  for (final screen in [
    'Simple home',
    'Full Daily verse',
    'Full verse screen',
  ]) {
    testWidgets('$screen: verses laid on top draw each picture once', (
      t,
    ) async {
      await startApp(
        t,
        Phone.normal,
        readerPrefs(
          mode: screen.startsWith('Simple') ? 'simple' : 'full',
          lang: 'en',
          dark: true,
        ),
      );
      if (screen == 'Full verse screen') await _openFullVerse(t);
      for (var i = 0; i < 4; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await t.pump(const Duration(milliseconds: 16));
      }
      // Hold a swipe a third of the way, with both verses' pictures ready.
      final g = await t.startGesture(const Offset(300, 520));
      for (var i = 0; i < 7; i++) {
        await g.moveBy(const Offset(-20, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      for (var i = 0; i < 4; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.moveBy(const Offset(-1, 0));
      await t.pump(const Duration(milliseconds: 16));
      final pages = Bleed.debugPaintedPages;
      final most = Bleed.debugPaintedWidth;
      await g.up();
      await t.pumpAndSettle();
      expect(pages, 2, reason: 'both verses should be on screen');
      expect(most, lessThanOrEqualTo(Phone.normal.size.width + 1));
    });
  }

  for (final screen in [
    'Simple home',
    'Full Daily verse',
    'Full verse screen',
  ]) {
    testWidgets('$screen: a slide builds only the verse coming in', (t) async {
      await startApp(
        t,
        Phone.normal,
        readerPrefs(
          mode: screen.startsWith('Simple') ? 'simple' : 'full',
          lang: 'en',
          dark: true,
        ),
      );
      if (screen == 'Full verse screen') await _openFullVerse(t);
      final pages = t.stateList<State>(find.byType(ScrollFade)).toSet();
      final before = pages.length;
      await t.tap(find.byTooltip('Next').last);
      for (var f = 0; f < 40; f++) {
        await t.pump(const Duration(milliseconds: 16));
        pages.addAll(t.stateList<State>(find.byType(ScrollFade)));
      }
      await t.pumpAndSettle();
      // Before 19 Dec: 3 (the verse on screen again as the slide started,
      // and the new verse again as it landed).
      expect(pages.length - before, 1);
    });
  }

  testWidgets('Full verse screen Next never rebuilds the verses mid-slide', (
    t,
  ) async {
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: true),
    );
    await _openFullVerse(t);
    var built = 0;
    debugOnRebuildDirtyWidget = (e, _) {
      if (e.widget.runtimeType.toString() == '_VersePage') built++;
    };
    try {
      await t.tap(find.byTooltip('Next').last);
      for (var f = 0; f < 18; f++) {
        await t.pump(const Duration(milliseconds: 16));
      }
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    // One update of the verse on screen as the slide starts. Before 19 Dec
    // the page change halfway rebuilt both verses again: 3.
    expect(built, lessThanOrEqualTo(1));
    await t.pumpAndSettle();
  });

  testWidgets('the bottom fade is right on a verse\'s very first frame', (
    t,
  ) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(300, 400);
    addTearDown(t.view.reset);
    Widget page() => Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFF000000),
        child: ScrollFade(
          builder: (controller) => ListView(
            controller: controller,
            children: [
              for (var i = 0; i < 40; i++)
                Container(height: 20, color: const Color(0xFFFFFFFF)),
            ],
          ),
        ),
      ),
    );
    const strip = Rect.fromLTWH(0, 385, 300, 15);
    await t.pumpWidget(page());
    final first = await _pixels(t, strip);
    await t.pumpAndSettle();
    final settled = await _pixels(t, strip);
    // Faded: the last row is far from white.
    final lastRow = settled.sublist(settled.length - 300 * 4);
    final reds = [for (var i = 0; i < lastRow.length; i += 4) lastRow[i]];
    expect(reds.reduce((a, b) => a > b ? a : b), lessThan(128));
    // Before 19 Dec the first frame drew the bottom unfaded.
    expect(first, settled);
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
