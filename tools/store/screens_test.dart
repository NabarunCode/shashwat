// Renders the app screens used in the Google Play screenshots, from the real
// app. Run after a visual change:
//   flutter test tools/store/screens_test.dart
//   NODE_PATH=$(npm root -g) node tools/store/compose.js
// It writes build/store/raw/*.png; compose.js adds the frame and the caption
// and writes the pictures for Play to build/store/.
//
// The tablet screens (raw/tablet7, raw/tablet10) go on Play as they are:
// Google asks for no added text on them.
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

/// A folder under [out], the screen in dp, the pixels per dp, and the room
/// the system bars take. Play wants 9:16 or 16:9 for tablets.
typedef Device = (String folder, Phone screen, double ratio, FakeViewPadding);
const devices = <Device>[
  ('', phone, 2, FakeViewPadding(top: 64, bottom: 32)),
  // 1080 x 1920, held upright.
  (
    'tablet7/',
    Phone('tablet7', Size(600, 1066.6), 1),
    1.8,
    FakeViewPadding(top: 43, bottom: 29),
  ),
  // 2560 x 1440, on its side.
  (
    'tablet10/',
    Phone('tablet10', Size(1280, 720), 1),
    2,
    FakeViewPadding(top: 48, bottom: 32),
  ),
];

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
    final file = File('$out/$name.png')..parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  debugDisableShadows = true;
  repaint(root);
  await t.pump();
}

void main() {
  setUpAll(loadAppFonts);
  for (final device in devices) {
    screens(device);
  }
}

void screens(Device device) {
  final (folder, screen, ratio, bars) = device;

  Future<void> start(
    WidgetTester t,
    Map<String, Object> prefs, {
    ListenController? listen,
  }) async {
    // Room for the phone's own bars, as on a real phone.
    t.view.padding = bars;
    t.view.viewPadding = bars;
    await startApp(
      t,
      screen,
      prefs,
      pixelRatio: ratio,
      listen: listen,
      clock: clock,
    );
  }

  Future<void> tab(WidgetTester t, int i) async {
    // The bar along the bottom, or down the side of a tablet held sideways.
    final bottom = find.byType(NavigationDestination);
    await t.tap(
      bottom.evaluate().isNotEmpty
          ? bottom.at(i)
          : find
                .descendant(
                  of: find.byType(NavigationRail),
                  matching: find.byType(Icon),
                )
                .at(i),
    );
    await t.pumpAndSettle();
  }

  testWidgets('${folder}1 the verse of the day', (t) async {
    await start(t, reader('simple', '2.47'));
    expect(find.text("Today's verse"), findsOneWidget);
    await snap(t, '${folder}1-daily');
  });

  testWidgets('${folder}2 Listen, words lighting up', (t) async {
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
    await snap(t, '${folder}2-listen');
    await listen.stop();
  });

  testWidgets('${folder}3 at night', (t) async {
    await start(t, reader('simple', '6.19', dark: true));
    await snap(t, '${folder}3-night');
  });

  testWidgets('${folder}4 Bengali, larger text', (t) async {
    await start(
      t,
      reader(
        'simple',
        '10.20',
        lang: 'bn',
        // At the larger step a link is cut in half on a tablet on its side.
        textStep: folder == 'tablet10/' ? 0 : 1,
      ),
    );
    await snap(t, '${folder}4-bengali');
  });

  testWidgets('${folder}5 Hindi', (t) async {
    await start(t, reader('simple', '9.26', lang: 'hi'));
    await snap(t, '${folder}5-hindi');
  });

  testWidgets('${folder}6 Feelings', (t) async {
    await start(t, reader('full', '2.47'));
    await tab(t, 2);
    await snap(t, '${folder}6-feelings');
  });

  testWidgets('${folder}7 chapters', (t) async {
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
    await snap(t, '${folder}7-chapters');
  });

  testWidgets('${folder}8 the Sanskrit', (t) async {
    await start(t, reader('simple', '10.41'));
    // A tablet held sideways always shows it.
    final show = find.text('Show full verse');
    if (show.evaluate().isNotEmpty) {
      await t.tap(show);
      await t.pumpAndSettle();
    }
    await snap(t, '${folder}8-sanskrit');
  });
}
