// D48: Verse of the day walks a hand-picked daily list of self-contained
// items; Previous, Next and a swipe move through that list.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/data/daily_verses.dart';
import 'package:shashwat/screens/full_home.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  test('every daily item exists, stands alone and is at most 3 verses', () {
    final lib = realLibrary;
    expect(dailyVerseIds.toSet().length, dailyVerseIds.length);
    for (final id in dailyVerseIds) {
      final v = lib.byId(id);
      expect(v, isNotNull, reason: id);
      final group = lib.groupOf(v!);
      expect(group.first.id, id, reason: '$id starts mid-group');
      expect(group.length, lessThanOrEqualTo(3), reason: id);
      expect(v.chapter, greaterThan(1), reason: id);
    }
  });

  test('one item a day, in order, wrapping round', () {
    final lib = realLibrary;
    final first = DateTime(2026, 12, 1);
    expect(lib.today(first, first).id, dailyVerseIds.first);
    expect(
      lib.today(first.add(const Duration(days: 1)), first).id,
      dailyVerseIds[1],
    );
    expect(lib.today(first, first, offset: -1).id, dailyVerseIds.last);
  });

  testWidgets('Previous, Next and swipe move through the daily list', (
    t,
  ) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
    });
    final lib = realLibrary;
    String shown() =>
        (t.widget(find.byType(TodayVerseCard)) as TodayVerseCard).verse.id;
    final start = shown();
    final i = dailyVerseIds.indexOf(start);
    expect(i, isNonNegative);
    final next = find.byKey(const ValueKey('daily-next'));
    await t.scrollUntilVisible(next, 200);
    await t.pumpAndSettle();
    await t.tap(next);
    await t.pumpAndSettle();
    expect(shown(), dailyVerseIds[(i + 1) % dailyVerseIds.length]);
    await t.tap(find.byKey(const ValueKey('daily-previous')));
    await t.pumpAndSettle();
    expect(shown(), start);
    await t.fling(
      find.byKey(const ValueKey('daily-swipe')),
      const Offset(-300, 0),
      1000,
    );
    await t.pumpAndSettle();
    expect(shown(), dailyVerseIds[(i + 1) % dailyVerseIds.length]);
    expect(lib.byId(shown()), isNotNull);
  });

  String shownId(WidgetTester t) =>
      (t.widget(find.byType(TodayVerseCard)) as TodayVerseCard).verse.id;

  testWidgets('a short drag springs back to the same verse', (t) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
    });
    final start = shownId(t);
    final g = await t.startGesture(const Offset(300, 400));
    await g.moveBy(const Offset(-20, 0));
    await g.moveBy(const Offset(-30, 0));
    await t.pump(const Duration(milliseconds: 400));
    await g.up();
    await t.pumpAndSettle();
    expect(shownId(t), start);
    // The card is back in place, not left half off the screen.
    // The page margin, as in Simple view (D56).
    expect(t.getTopLeft(find.byType(TodayVerseCard)).dx, closeTo(20, 1));
  });

  testWidgets('fast taps chain like swipes, never leave the card off screen', (
    t,
  ) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
    });
    final i = dailyVerseIds.indexOf(shownId(t));
    final next = find.byKey(const ValueKey('daily-next'));
    await t.scrollUntilVisible(next, 200);
    await t.pumpAndSettle();
    await t.tap(next);
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(next); // mid-slide: finishes the first, then moves on
    await t.pumpAndSettle();
    await t.tap(next);
    await t.pumpAndSettle();
    expect(shownId(t), dailyVerseIds[(i + 3) % dailyVerseIds.length]);
    // The page margin, as in Simple view (D56).
    expect(t.getTopLeft(find.byType(TodayVerseCard)).dx, closeTo(20, 1));
  });

  testWidgets('after a step: plain verse number, no Today button (D55)', (
    t,
  ) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
    });
    final start = shownId(t);
    expect(find.byKey(const ValueKey('daily-today')), findsNothing);
    await t.fling(
      find.byKey(const ValueKey('daily-swipe')),
      const Offset(-250, 0),
      1200,
    );
    await t.pumpAndSettle();
    expect(find.text("Today's verse"), findsNothing);
    expect(find.text('Verse'), findsOneWidget);
    expect(find.byKey(const ValueKey('daily-today')), findsNothing);
    expect(find.text('Today'), findsNothing);
    // Previous is the way back.
    final previous = find.byKey(const ValueKey('daily-previous'));
    await t.ensureVisible(previous);
    await t.pumpAndSettle();
    await t.tap(previous);
    await t.pumpAndSettle();
    expect(shownId(t), start);
    expect(find.text("Today's verse"), findsOneWidget);
  });

  testWidgets('Remove animations: a step jumps, nothing slides', (t) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
    });
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pump();
    final i = dailyVerseIds.indexOf(shownId(t));
    final next = find.byKey(const ValueKey('daily-next'));
    await t.scrollUntilVisible(next, 200);
    await t.pumpAndSettle();
    await t.tap(next);
    await t.pump();
    expect(shownId(t), dailyVerseIds[(i + 1) % dailyVerseIds.length]);
    // The page margin, as in Simple view (D56).
    expect(t.getTopLeft(find.byType(TodayVerseCard)).dx, closeTo(20, 1));
  });
}
