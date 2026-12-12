// Chapter wheel (D58): a newly finished chapter's spoke draws itself once,
// only when the wheel is on screen; never for chapters finished before;
// never with "Remove animations".
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/chapter_wheel.dart';

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  final library = VerseLibrary.parse(File('data/gita.json').readAsStringSync());
  final ch1 = [
    for (final v in library.verses)
      if (v.chapter == 1) v.id,
  ];
  final frames = Platform.environment['WHEEL_FRAMES'] != null;

  setUpAll(() async {
    final sdk = File(Platform.resolvedExecutable)
        .parent
        .parent
        .parent
        .parent
        .parent
        .parent
        .path;
    await _font('MaterialIcons', [
      '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
    await _font('Hind', [
      'assets/fonts/Hind-Regular.ttf',
      'assets/fonts/Hind-SemiBold.ttf',
      'assets/fonts/Hind-Bold.ttf',
    ]);
    await _font('HindSiliguri', [
      'assets/fonts/HindSiliguri-Regular.ttf',
      'assets/fonts/HindSiliguri-SemiBold.ttf',
      'assets/fonts/HindSiliguri-Bold.ttf',
    ]);
  });

  Future<AppState> open(
    WidgetTester t,
    Map<String, Object> prefs, {
    bool reduce = false,
    String lang = 'en',
  }) async {
    t.view.physicalSize = const Size(390, 844) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    if (reduce) {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    SharedPreferences.setMockInitialValues({
      'mode': 'full',
      'language': lang,
      'theme': lang == 'bn' ? 'light' : 'dark',
      'reading_path': 'full',
      'reveal_all': true,
      'first_launch': '2026-12-01',
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
      'read_verses': [...ch1, '2.1', '2.2'],
      ...prefs,
    });
    final state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => DateTime(2026, 12, 13, 9),
    );
    await t.pumpWidget(ShashwatApp(state: state, library: library));
    await t.pumpAndSettle();
    return state;
  }

  Future<void> scrollToWheel(WidgetTester t) async {
    final down = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await t.scrollUntilVisible(
      find.byType(ChapterWheel),
      120,
      scrollable: down.first,
    );
    final pos = t.state<ScrollableState>(down.first).position;
    pos.jumpTo(pos.maxScrollExtent);
    await t.pump();
  }

  testWidgets('first look after the update: no replay, current state saved', (
    t,
  ) async {
    final state = await open(t, {});
    expect(state.wheelSeen, {1});
  });

  testWidgets('a new chapter waits until the wheel is on screen, then plays', (
    t,
  ) async {
    final state = await open(t, {'wheel_seen_full': <String>[]});
    // Below the fold: not played, not marked seen.
    expect(state.wheelSeen, isEmpty);
    await scrollToWheel(t);
    expect(state.wheelSeen, {1});
    await t.pump(const Duration(milliseconds: 350));
    await t.pump(ChapterWheel.duration);
    await t.pumpAndSettle();
  });

  testWidgets('Remove animations: marked seen at once, nothing plays', (
    t,
  ) async {
    final state = await open(t, {'wheel_seen_full': <String>[]}, reduce: true);
    expect(state.wheelSeen, {1});
    expect(t.hasRunningAnimations, isFalse);
  });

  // WHEEL_FRAMES=1 flutter test test/wheel_motion_test.dart
  // writes the real frames to build/wheel/ for the before/after GIF.
  for (final lang in ['en', 'bn']) {
    testWidgets('frames $lang', skip: !frames, (t) async {
      await open(t, {'wheel_seen_full': <String>[]}, lang: lang);
      await scrollToWheel(t);
      final card = find.ancestor(
        of: find.byType(ChapterWheel),
        matching: find.byType(Card),
      );
      Future<void> grab(int i) async {
        final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first,
        );
        final r = t.getRect(card.first);
        await t.runAsync(() async {
          final full = await boundary.toImage(pixelRatio: 2);
          final rec = ui.PictureRecorder();
          ui.Canvas(rec).drawImageRect(
            full,
            Rect.fromLTWH(r.left * 2, r.top * 2, r.width * 2, r.height * 2),
            Rect.fromLTWH(0, 0, r.width * 2, r.height * 2),
            Paint(),
          );
          final img = await rec.endRecording().toImage(
            (r.width * 2).round(),
            (r.height * 2).round(),
          );
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/wheel').createSync(recursive: true);
          File('build/wheel/$lang-${i.toString().padLeft(2, '0')}.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      await grab(0);
      await t.pump(const Duration(milliseconds: 350));
      for (var i = 1; i <= 30; i++) {
        await t.pump(const Duration(milliseconds: 30));
        await grab(i);
      }
      await t.pumpAndSettle();
    });
  }
}
