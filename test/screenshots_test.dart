// Renders the main screens with the real fonts into build/screenshots/.
// Run with: flutter test test/screenshots_test.dart
// Also a smoke test that every screen renders with the real fonts.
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
    await _font('Gotu', ['assets/fonts/Gotu-Regular.ttf']);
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

  final library = VerseLibrary.parse(
    File('assets/data/verses.sample.json').readAsStringSync(),
    isSample: true,
  );
  // The full dataset, as the phone build has it.
  final real = VerseLibrary.parse(File('data/gita.json').readAsStringSync());

  Future<void> shot(
    WidgetTester tester,
    String name,
    Map<String, Object> prefs, {
    Future<void> Function()? then,
    VerseLibrary? data,
    Size size = const Size(390, 844),
    bool settle = true,
  }) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
      ...prefs,
    });
    // 2026-12-13 is 6 days after first launch: today's verse is 2.58.
    final state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => DateTime(2026, 12, 13, 9),
    );
    await tester.pumpWidget(
      ShashwatApp(state: state, library: data ?? library),
    );
    await tester.pumpAndSettle();
    if (then != null) await then();
    if (settle) await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first,
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/screenshots').createSync(recursive: true);
      File('build/screenshots/$name.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  const base = {'first_launch': '2026-12-07', 'theme': 'dark'};
  testWidgets('welcome', (t) => shot(t, '1-welcome', {...base}));
  testWidgets(
    'full',
    (t) => shot(t, '2-full-home', {
      ...base,
      'mode': 'full',
      'reveal_all': true,
      'active_days': ['2026-12-07', '2026-12-08', '2026-12-10'],
    }),
  );
  testWidgets(
    'verse',
    (t) => shot(
      t,
      '3-verse',
      {...base, 'mode': 'full'},
      then: () async {
        await t.ensureVisible(find.byKey(const ValueKey('daily-passage')));
        await t.tap(find.byKey(const ValueKey('daily-passage')));
      },
    ),
  );
  testWidgets(
    'simple-bn',
    (t) => shot(t, '4-simple-bengali', {
      ...base,
      'mode': 'simple',
      'language': 'bn',
    }),
  );
  testWidgets(
    'full-light',
    (t) => shot(t, '6-full-home-light', {
      ...base,
      'mode': 'full',
      'theme': 'light',
      'reveal_all': true,
      'active_days': ['2026-12-07', '2026-12-08', '2026-12-10'],
    }),
  );
  testWidgets(
    'simple-bn-light',
    (t) => shot(t, '7-simple-bengali-light', {
      ...base,
      'mode': 'simple',
      'language': 'bn',
      'theme': 'light',
    }),
  );
  testWidgets(
    'verse-light',
    (t) => shot(
      t,
      '8-verse-light',
      {...base, 'mode': 'full', 'theme': 'light'},
      then: () async {
        await t.ensureVisible(find.byKey(const ValueKey('daily-passage')));
        await t.tap(find.byKey(const ValueKey('daily-passage')));
      },
    ),
  );
  testWidgets(
    'read-wisdom',
    (t) => shot(
      t,
      '9-read-wisdom-path',
      {...base, 'mode': 'full', 'reading_path': 'wisdom'},
      then: () async {
        await t.tap(find.text('Read').last);
      },
    ),
  );
  testWidgets(
    'simple-en',
    (t) => shot(t, '5-simple-english', {...base, 'mode': 'simple'}),
  );

  // Real data on a Samsung-sized screen (1080 x 2197 px is about 411 x 837).
  // First launch on 13 Dec makes today's verse 1.1.
  const phone = Size(411, 837);
  const realBase = {'first_launch': '2026-12-13', 'theme': 'dark'};
  testWidgets(
    'phone-simple-en',
    (t) => shot(
      t,
      'phone-1-simple-en-1.1',
      {...realBase, 'mode': 'simple', 'last_verse': '1.1'},
      data: real,
      size: phone,
    ),
  );
  // Mid-swipe: the verse follows the finger, the next one slides in.
  testWidgets(
    'phone-simple-en-swiping',
    (t) => shot(
      t,
      'phone-7-simple-en-swiping',
      {...realBase, 'mode': 'simple', 'last_verse': '2.47'},
      data: real,
      size: phone,
      settle: false,
      then: () async {
        final g = await t.startGesture(t.getCenter(find.byType(PageView)));
        for (var i = 0; i < 8; i++) {
          await g.moveBy(const Offset(-20, 0));
        }
        await t.pump();
      },
    ),
  );
  testWidgets(
    'phone-simple-bn-group',
    (t) => shot(
      t,
      'phone-2-simple-bn-1.26',
      {...realBase, 'mode': 'simple', 'language': 'bn', 'last_verse': '1.26'},
      data: real,
      size: phone,
      then: () async {
        for (var i = 0; i < 30; i++) {
          if (find.textContaining('১.২৬').evaluate().isNotEmpty) break;
          await t.tap(find.byTooltip('পরের শ্লোক'));
          await t.pumpAndSettle();
        }
        expect(find.textContaining('১.২৬'), findsOneWidget);
      },
    ),
  );
  testWidgets(
    'phone-full-en',
    (t) => shot(
      t,
      'phone-3-full-en',
      {...realBase, 'mode': 'full'},
      data: real,
      size: phone,
    ),
  );
  // Largest Simple text size, where long half-verses split at the pada.
  testWidgets(
    'phone-simple-en-big',
    (t) => shot(
      t,
      'phone-4-simple-en-1.1-big',
      {
        ...realBase,
        'mode': 'simple',
        'simple_text_step': 2,
        'last_verse': '1.1',
      },
      data: real,
      size: phone,
    ),
  );
  testWidgets(
    'phone-simple-bn-big',
    (t) => shot(
      t,
      'phone-5-simple-bn-1.26-big',
      {
        ...realBase,
        'mode': 'simple',
        'language': 'bn',
        'simple_text_step': 2,
        'last_verse': '1.26',
      },
      data: real,
      size: phone,
      then: () async {
        for (var i = 0; i < 30; i++) {
          if (find.textContaining('১.২৬').evaluate().isNotEmpty) break;
          await t.tap(find.byTooltip('পরের শ্লোক'));
          await t.pumpAndSettle();
        }
      },
    ),
  );
  testWidgets(
    'phone-simple-bn-open',
    (t) => shot(
      t,
      'phone-6-simple-bn-1.26-sanskrit-open',
      {
        ...realBase,
        'mode': 'simple',
        'language': 'bn',
        'full_sanskrit': true,
        'last_verse': '1.26',
      },
      data: real,
      size: phone,
      then: () async {
        for (var i = 0; i < 30; i++) {
          if (find.textContaining('১.২৬').evaluate().isNotEmpty) break;
          await t.tap(find.byTooltip('পরের শ্লোক'));
          await t.pumpAndSettle();
        }
      },
    ),
  );
}
