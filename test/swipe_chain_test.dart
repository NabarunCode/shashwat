// Swipes chain like a photo gallery (after code 28, Nabarun): a second
// flick right after the first lands, or even while it is still settling,
// must move on again, in Simple and in Full view. Code 28 ignored it until
// the first slide had fully settled.
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/daily_verses.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/verse_screen.dart';

import 'support/ui_harness.dart';

Future<void> _flick(WidgetTester t) =>
    t.flingFrom(const Offset(320, 420), const Offset(-200, 0), 1500);

/// Real frames (about 60 a second) for [ms]: one long pump would jump the
/// clock in a single frame and the fling would never get going.
Future<void> _frames(WidgetTester t, int ms) async {
  for (var e = 0; e < ms; e += 16) {
    await t.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  setUpAll(loadAppFonts);

  for (final gap in [40, 120, 250, 450]) {
    testWidgets('Simple: three flicks $gap ms apart move three verses', (
      t,
    ) async {
      final state = await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'simple', lang: 'en', dark: false),
      );
      final lib = realLibrary;
      var g = lib.groupOf(lib.byId(state.lastVerseId!)!);
      final want = <String>[];
      for (var i = 0; i < 3; i++) {
        g = lib.nextGroup(g.last, wisdomOnly: state.wisdomOnly)!;
        want.add(g.first.id);
      }
      for (var i = 0; i < 3; i++) {
        await _flick(t);
        await _frames(t, gap);
      }
      await t.pumpAndSettle();
      expect(state.lastVerseId, want.last, reason: 'expected $want');
    });

    testWidgets('Full Verse of the day: three flicks $gap ms apart', (t) async {
      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'full', lang: 'en', dark: false),
      );
      String shown() =>
          (t.widget(find.byType(TodayVerseCard)) as TodayVerseCard).verse.id;
      final i = dailyVerseIds.indexOf(shown());
      for (var k = 0; k < 3; k++) {
        await _flick(t);
        await _frames(t, gap);
      }
      await t.pumpAndSettle();
      expect(shown(), dailyVerseIds[(i + 3) % dailyVerseIds.length]);
      // The page margin, as in Simple view (D56).
      expect(t.getTopLeft(find.byType(TodayVerseCard)).dx, closeTo(20, 1));
    });

    testWidgets('Verse screen: three flicks $gap ms apart', (t) async {
      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'full', lang: 'en', dark: false),
      );
      final read = find.byKey(const ValueKey('daily-passage'));
      await t.scrollUntilVisible(
        read,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.tap(read);
      await t.pumpAndSettle();
      expect(find.byType(VerseScreen), findsOneWidget);
      final pager = find.descendant(
        of: find.byType(VerseScreen),
        matching: find.byType(PageView),
      );
      double page() => (t.widget(pager) as PageView).controller!.page!;
      final start = page();
      for (var k = 0; k < 3; k++) {
        await _flick(t);
        await _frames(t, gap);
      }
      await t.pumpAndSettle();
      expect(page(), start + 3);
    });
  }
}
