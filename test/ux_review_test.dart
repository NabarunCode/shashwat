// Walks every view, language, reading path and text size on a small phone
// (360x640, phone font size 1.3) with the real verse data. A layout overflow
// fails the test. Screens are saved to build/ux/ for a visual check.
// Run with: flutter test test/ux_review_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/widgets/language_picker.dart';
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

  final real = VerseLibrary.parse(File('data/gita.json').readAsStringSync());

  Future<void> save(WidgetTester t, String name) async {
    await t.pumpAndSettle();
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first,
    );
    await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/ux').createSync(recursive: true);
      File('build/ux/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<AppState> start(WidgetTester t, Map<String, Object> prefs) async {
    t.view.physicalSize = const Size(360, 640) * 2;
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
      // Simple view already opened today (D76).
      'simple_day': '2026-12-13',
      ...prefs,
    });
    final state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => DateTime(2026, 12, 13, 9),
    );
    await t.pumpWidget(ShashwatApp(state: state, library: real));
    await t.pumpAndSettle();
    return state;
  }

  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('settings $lang', (t) async {
      await start(t, {
        'first_launch': '2026-12-07',
        'theme': 'dark',
        'language': lang,
        'mode': 'full',
      });
      await t.tap(find.byIcon(Icons.settings_outlined));
      await save(t, 'settings-$lang');
    });
    testWidgets('simple today $lang', (t) async {
      await start(t, {
        'first_launch': '2026-12-07',
        'theme': 'dark',
        'language': lang,
        'mode': 'simple',
        'text_step': 1,
      });
      await save(t, 'simple-today-$lang');
    });
    for (final path in ['full', 'wisdom']) {
      for (final step in [0, 3]) {
        final tag = '$lang-$path-${step == 0 ? '1x' : '175x'}';
        final prefs = <String, Object>{
          'first_launch': '2026-12-07',
          'theme': 'dark',
          'language': lang,
          'reading_path': path,
          'text_step': step,
          'last_verse': '2.47',
          'favourites': ['2.47', '6.5'],
        };

        testWidgets('simple $tag', (t) async {
          final state = await start(t, {...prefs, 'mode': 'simple'});
          await save(t, 'simple-$tag');
          // Swipe left goes to the next verse on the chosen path.
          final before = state.lastVerseId;
          await t.fling(
            find.byType(ListView).first,
            const Offset(-300, 0),
            1000,
          );
          await t.pumpAndSettle();
          expect(state.lastVerseId, isNot(before));
          await t.fling(
            find.byType(ListView).first,
            const Offset(300, 0),
            1000,
          );
          await t.pumpAndSettle();
          expect(state.lastVerseId, before);
        });

        testWidgets('full $tag', (t) async {
          final state = await start(t, {
            ...prefs,
            'mode': 'full',
            'reveal_all': true,
          });
          await save(t, 'full-today-$tag');
          // The chapter wheel card opens the current chapter (D55).
          await t.scrollUntilVisible(
            find.byKey(const ValueKey('browse')),
            200,
            // The page's own scroll; the pages themselves swipe sideways.
            scrollable: find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .first,
          );
          await save(t, 'full-today-progress-$tag');
          // The wheel opens the chapter you are in (D55).
          await t.tap(find.byKey(const ValueKey('browse')));
          await save(t, 'chapter-$tag');
          await t.tap(find.byType(ListTile).at(2));
          await save(t, 'verse-$tag');
          // One verse screen (D44): the same round language and text size
          // buttons as the home screens, no bare view-switch icon.
          expect(find.byType(LanguageButton), findsOneWidget);
          expect(find.byIcon(Icons.text_fields), findsNothing);
          expect(state.mode, AppMode.full);
        });
      }
    }
  }
}
