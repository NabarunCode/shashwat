// DRAFT: renders the 11 Dec feature samples into build/samples/.
// flutter test test/samples_draft_test.dart
import 'dart:convert';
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
import 'package:shashwat/theme.dart';
import 'package:shashwat/widgets/samples_draft.dart';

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

  final logo = Image.memory(
    File('android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png')
        .readAsBytesSync(),
    fit: BoxFit.cover,
  );
  final real = VerseLibrary.parse(File('data/gita.json').readAsStringSync());
  final raw = jsonDecode(File('data/gita.json').readAsStringSync()) as Map;
  Map verse(String id) =>
      (raw['verses'] as List).firstWhere((v) => v['id'] == id) as Map;

  Future<void> grab(WidgetTester tester, String name) async {
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final keyed = find.byKey(const ValueKey('sample'));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      keyed.evaluate().isNotEmpty ? keyed : find.byType(RepaintBoundary).first,
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/samples').createSync(recursive: true);
      File('build/samples/$name.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<void> app(
    WidgetTester tester,
    String name,
    Map<String, Object> prefs, {
    bool drafts = false,
    Future<void> Function()? then,
  }) async {
    showDraftSamples = drafts;
    tester.view.physicalSize = const Size(390, 844) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
      'first_launch': '2026-12-01',
      ...prefs,
    });
    final state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => DateTime(2026, 12, 13, 9),
    );
    await tester.pumpWidget(ShashwatApp(state: state, library: real));
    await tester.pumpAndSettle();
    if (then != null) {
      await then();
      await tester.pumpAndSettle();
    }
    await grab(tester, name);
  }

  Future<void> bare(
    WidgetTester tester,
    String name,
    Widget child,
    Size size, {
    String font = 'Hind',
  }) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    Palette.isDark = true;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: font,
          fontFamilyFallback: const ['HindSiliguri', 'Hind', 'Gotu'],
        ),
        home: Scaffold(
          backgroundColor: const Color(0xFF071C1F),
          body: Center(
            child: RepaintBoundary(key: const ValueKey('sample'), child: child),
          ),
        ),
      ),
    );
    await grab(tester, name);
  }

  // 1. Murals: own card vs chapter mural, Simple view.
  for (final (lang, theme, id) in [
    ('en', 'dark', '2.47'),
    ('en', 'dark', '2.49'),
    ('bn', 'light', '1.2'),
    ('bn', 'light', '6.10'),
  ]) {
    testWidgets(
      'mural $lang $id',
      (t) => app(t, 'mural-$lang-$id', {
        'mode': 'simple',
        'language': lang,
        'theme': theme,
        'last_verse': id,
        'reading_path': 'full',
      }),
    );
  }

  // 2. Wheel + weekly rhythm on Full home (already in the app).
  final ch1 = [for (var i = 1; i <= 47; i++) '1.$i'];
  final ch2 = [for (var i = 1; i <= 30; i++) '2.$i'];
  for (final (lang, theme) in [('en', 'dark'), ('bn', 'light')]) {
    testWidgets(
      'wheel $lang',
      (t) => app(
        t,
        'wheel-home-$lang',
        {
          'mode': 'full',
          'language': lang,
          'theme': theme,
          'reveal_all': true,
          'reading_path': 'full',
          'read_verses': [...ch1, ...ch2],
          'active_days': [
            '2026-12-08',
            '2026-12-09',
            '2026-12-11',
            '2026-12-13',
          ],
        },
        then: () async {
          await t.drag(find.byType(Scrollable).first, const Offset(0, -1200));
        },
      ),
    );
  }
  testWidgets('wheel frames', (t) async {
    for (var f = 0; f <= 30; f++) {
      await bare(
        t,
        'wheel-frame-${f.toString().padLeft(2, '0')}',
        Container(
          width: 260,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          decoration: BoxDecoration(
            color: Palette.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              WheelDrawDraft(
                finished: const {1},
                drawing: 2,
                t: f / 30,
                size: 180,
              ),
              const SizedBox(height: 12),
              Text(
                f / 30 < 0.6 ? '1 of 18 chapters' : '2 of 18 chapters',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Palette.textBright,
                ),
              ),
            ],
          ),
        ),
        const Size(300, 300),
      );
    }
  });

  // 4. Share: button beside the star, and the card itself.
  for (final d in [false, true]) {
    testWidgets(
      'share button $d',
      (t) => app(t, 'share-verse-${d ? 'after' : 'before'}', {
        'mode': 'simple',
        'language': 'en',
        'theme': 'dark',
        'last_verse': '2.47',
      }, drafts: d),
    );
  }
  for (final lang in ['en', 'bn']) {
    testWidgets('share card $lang', (t) {
      final v = verse('2.47');
      final bn = lang == 'bn';
      return bare(
        t,
        'share-card-$lang',
        ShareCardDraft(
          number: bn ? 'গীতা ২.৪৭' : 'Bhagavad Gita 2.47',
          meaning: v['translations'][lang]['plain'] as String,
          sanskrit: (bn ? v['bengali'] : v['devanagari']) as String,
          picture: 'assets/cards/2.47.webp',
          footer: bn ? 'শাশ্বত' : 'Shashwat',
          sub: bn ? 'বিনামূল্যে, বিজ্ঞাপন নেই' : 'Free, no ads',
          logo: logo,
        ),
        const Size(540, 800),
        font: bn ? 'HindSiliguri' : 'Hind',
      );
    });
  }

  // 5. Reminder: Settings before/after, and the notification.
  for (final (name, lang, theme, d) in [
    ('reminder-settings-en-before', 'en', 'dark', false),
    ('reminder-settings-en-after', 'en', 'dark', true),
    ('reminder-settings-bn-dark', 'bn', 'dark', true),
    ('reminder-settings-bn-light', 'bn', 'light', true),
  ]) {
    testWidgets(
      name,
      (t) => app(
        t,
        name,
        {'mode': 'simple', 'language': lang, 'theme': theme},
        drafts: d,
        then: () async {
          await t.tap(find.byIcon(Icons.settings_outlined).first);
          await t.pumpAndSettle();
          await t.drag(find.byType(ListView).first, const Offset(0, -330));
        },
      ),
    );
  }
  for (final lang in ['en', 'bn']) {
    testWidgets('notification $lang', (t) {
      final v = verse('2.47');
      final bn = lang == 'bn';
      return bare(
        t,
        'notification-$lang',
        NotificationMockDraft(
          title: bn ? 'আজকের শ্লোক · ২.৪৭' : 'Verse of the day · 2.47',
          body: v['translations'][lang]['plain'] as String,
          action: bn ? 'পড়ুন' : 'Read',
          logo: logo,
        ),
        const Size(390, 250),
        font: bn ? 'HindSiliguri' : 'Hind',
      );
    });
  }
}
