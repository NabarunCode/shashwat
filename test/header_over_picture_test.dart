// The header stays readable while the page scrolls (D105): the picture used
// to slide up behind the app's name and date with nothing between them, and
// since D100 every long verse scrolls there by itself.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/theme.dart';
import 'package:shashwat/widgets/scroll_fade.dart';

import 'support/ui_harness.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// What is painted behind the page alone (picture, scrim and card, no text),
/// inside [r].
Future<List<Color>> _behind(WidgetTester t, Rect r) async {
  final backdrop = t.renderObject(
    find.byWidgetPredicate((w) => '${w.runtimeType}' == '_BleedPaint').last,
  );
  final layer = backdrop.debugLayer! as OffsetLayer;
  final bytes = (await t.runAsync(() async {
    final image = await layer.toImage(r);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  }))!;
  return [
    for (var i = 0; i < bytes.length; i += 4)
      Color.fromARGB(bytes[i + 3], bytes[i], bytes[i + 1], bytes[i + 2]),
  ];
}

void main() {
  setUpAll(loadAppFonts);

  // Simple home, Full's Daily verse, and Full's own verse screen.
  for (final mode in ['simple', 'full', 'verse']) {
    for (final dark in [true, false]) {
      final tag = '$mode ${dark ? 'dark' : 'light'}';
      testWidgets('$tag: the title keeps its contrast at every scroll place', (
        t,
      ) async {
        await startApp(
          t,
          Phone.small,
          readerPrefs(
            mode: mode == 'simple' ? 'simple' : 'full',
            lang: 'en',
            dark: dark,
            textStep: 1,
          ),
        );
        await t.pumpAndSettle();
        if (mode == 'verse') {
          await t.tap(find.text('Read').last);
          await t.pumpAndSettle();
          // On this small phone the cards above push it below the fold (D121).
          await t.scrollUntilVisible(
            find.byKey(const ValueKey('chapter-1')),
            120,
            scrollable: find.byType(Scrollable).hitTestable().first,
          );
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('chapter-1')));
          await t.pumpAndSettle();
          await t.tap(find.textContaining('1.1').first);
          await t.pumpAndSettle();
        }
        // The picture loads outside the test's own clock: let it arrive.
        await _behind(t, const Rect.fromLTWH(0, 0, 1, 1));
        await t.pumpAndSettle();
        final title = t.getRect(find.text('Shashwat').last);
        // Simple and the Daily verse have the date under the name.
        final date = mode == 'verse'
            ? null
            : t.getRect(find.textContaining('13 Dec').first);
        var scrolled = 0.0;
        for (var i = 0; i <= 40; i++) {
          for (final (what, rect, colour) in [
            ('name', title, Palette.saffron),
            if (date != null) ('date', date, Palette.mutedSoft),
          ]) {
            final worst = (await _behind(
              t,
              rect,
            )).map((c) => _contrast(colour, c)).reduce(math.min);
            expect(
              worst,
              greaterThanOrEqualTo(4.5),
              reason: '$what, scrolled ${scrolled.round()} dp',
            );
          }
          final position = t
              .state<ScrollableState>(
                find
                    .descendant(
                      of: find.byType(ScrollFade).last,
                      matching: find.byType(Scrollable),
                    )
                    .first,
              )
              .position;
          position.jumpTo(math.min(scrolled + 6, position.maxScrollExtent));
          scrolled = position.pixels;
          await t.pump();
        }
        expect(scrolled, greaterThan(60), reason: 'the page never scrolled');
      });
    }
  }
}
