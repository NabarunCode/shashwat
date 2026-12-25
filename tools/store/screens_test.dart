// Renders the app screens used in the Google Play screenshots, from the real
// app. Run after a visual change:
//   flutter test tools/store/screens_test.dart
//   NODE_PATH=$(npm root -g) node tools/store/compose.js
// It writes build/store/raw/*.png; compose.js adds the frame and the caption
// and writes the pictures for Play to build/store/.
//
// Audio is a stand-in, so the Listen screen shows no real download.
//
// Lives outside test/, so the analyzer doesn't see it is a test.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/audio/word_times.dart';
import 'package:shashwat/widgets/listen_button.dart';

import '../../test/listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import '../../test/support/ui_harness.dart';

const out = 'build/store/raw';

/// Shown at exactly this many pixels in the store picture (two per dp).
const phone = Phone('store', Size(412, 760), 1);

/// The day whose verse of the day is 2.47.
DateTime clock() => DateTime(2027, 1, 5, 9);

Map<String, Object> reader(
  String mode,
  String verse, {
  String lang = 'en',
  bool dark = false,
  int textStep = 0,
  Map<String, Object> more = const {},
}) => {
  ...readerPrefs(mode: mode, lang: lang, dark: dark, textStep: textStep),
  'last_verse': verse,
  'simple_day': '2027-01-05',
  'reading_path': 'wisdom',
  'active_days': ['2027-01-03', '2027-01-04'],
  'favourites': ['2.47', '18.66', '6.5'],
  'reveal_all': false,
  ...more,
};

Future<void> turns(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<void> snap(WidgetTester t, String name) async {
  await turns(t);
  final root = t.binding.renderViews.first;
  // Tests draw shadows as black outlines; the pictures need the real ones.
  void repaint(RenderObject o) {
    o.markNeedsPaint();
    o.visitChildren(repaint);
  }

  debugDisableShadows = false;
  repaint(root);
  await t.pump();
  await t.runAsync(() async {
    final image = await (root.debugLayer! as OffsetLayer).toImage(
      Offset.zero & t.view.physicalSize,
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  debugDisableShadows = true;
  repaint(root);
  await t.pump();
}

void main() {
  setUpAll(loadAppFonts);

  Future<void> start(
    WidgetTester t,
    Map<String, Object> prefs, {
    ListenController? listen,
  }) async {
    // Room for the phone's own bars, as on a real phone.
    t.view.padding = const FakeViewPadding(top: 64, bottom: 32);
    t.view.viewPadding = const FakeViewPadding(top: 64, bottom: 32);
    await startApp(
      t,
      phone,
      prefs,
      pixelRatio: 2,
      listen: listen,
      clock: clock,
    );
  }

  Future<void> tab(WidgetTester t, int i) async {
    await t.tap(find.byType(NavigationDestination).at(i));
    await t.pumpAndSettle();
  }

  testWidgets('1 the verse of the day', (t) async {
    await start(t, reader('simple', '2.47'));
    expect(find.text("Today's verse"), findsOneWidget);
    await snap(t, '1-daily');
  });

  testWidgets('2 Listen, words lighting up', (t) async {
    final tmp = Directory.systemTemp.createTempSync('store');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final listen = ListenController(
      store: AudioStore(
        root: tmp,
        fetcher: FakeFetcher(
          serverFiles([
            for (final s in ['sa-spoken', 'en']) '$s/05/5.10.opus',
          ]),
        ),
      ),
      backend: FakeBackend(verseLength: const Duration(seconds: 600)),
      chapterVerseIds: (_) => ['5.10'],
    );
    await start(t, reader('simple', '5.10'), listen: listen);
    await t.runAsync(() async => t.tap(find.byType(ListenButton)));
    await turns(t);
    expect(listen.status, ListenStatus.playing);
    listen.spokenWord.value = const SpokenWord('5.10', 'en', 6);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await snap(t, '2-listen');
    await listen.stop();
  });

  testWidgets('3 at night', (t) async {
    await start(t, reader('simple', '6.19', dark: true));
    await snap(t, '3-night');
  });

  testWidgets('4 Bengali, larger text', (t) async {
    await start(t, reader('simple', '10.20', lang: 'bn', textStep: 1));
    await snap(t, '4-bengali');
  });

  testWidgets('5 Hindi', (t) async {
    await start(t, reader('simple', '9.26', lang: 'hi'));
    await snap(t, '5-hindi');
  });

  testWidgets('6 Feelings', (t) async {
    await start(t, reader('full', '2.47'));
    await tab(t, 2);
    await snap(t, '6-feelings');
  });

  testWidgets('7 chapters', (t) async {
    await start(
      t,
      reader(
        'full',
        '2.47',
        more: {
          'read_verses': [for (var v = 11; v < 48; v++) '2.$v'],
        },
      ),
    );
    await tab(t, 1);
    await snap(t, '7-chapters');
  });

  testWidgets('8 the Sanskrit', (t) async {
    await start(t, reader('simple', '10.41'));
    await t.tap(find.text('Show full verse'));
    await t.pumpAndSettle();
    await snap(t, '8-sanskrit');
  });
}
