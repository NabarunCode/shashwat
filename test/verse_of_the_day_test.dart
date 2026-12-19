// D48: Verse of the day walks a hand-picked daily list of self-contained
// items; Previous, Next and a swipe move through that list.
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/verse_library.dart';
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

  group('real start date', () {
    setUp(() => VerseLibrary.dailyStart = VerseLibrary.gitaJayanti2026);
    tearDown(() => VerseLibrary.dailyStart = DateTime.utc(2026, 12, 7));

    test('one item a day, in order, wrapping round', () {
      final lib = realLibrary;
      // The list starts on Gita Jayanti, 20 Dec 2026, for everyone (D75).
      final first = DateTime(2026, 12, 20);
      expect(lib.today(first).id, dailyVerseIds.first);
      expect(lib.today(DateTime(2026, 12, 21)).id, dailyVerseIds[1]);
      expect(lib.today(first, offset: -1).id, dailyVerseIds.last);
      expect(lib.today(DateTime(2026, 12, 19)).id, dailyVerseIds.last);
      final n = dailyVerseIds.length;
      expect(lib.today(first.add(Duration(days: n + 2))).id, dailyVerseIds[2]);
    });

    test('everyone sees the same verse on the same date (D75)', () {
      final lib = realLibrary;
      // Time of day makes no difference, nor does when the app was installed
      // (today() no longer takes the first launch at all).
      final morning = lib.today(DateTime(2027, 3, 4, 6, 1)).id;
      final night = lib.today(DateTime(2027, 3, 4, 23, 59)).id;
      expect(night, morning);
      expect(VerseLibrary.dayNumber(DateTime(2027, 3, 4)), 74);
    });

    test('a day when the clocks change never repeats or skips an item', () {
      // Local dates on both sides of a daylight-saving change still count as
      // one day each (counted on UTC dates, not local midnights).
      for (final d in [DateTime(2027, 3, 14), DateTime(2027, 11, 7)]) {
        final before = VerseLibrary.dayNumber(
          d.subtract(const Duration(days: 1)),
        );
        final day = VerseLibrary.dayNumber(d);
        final after = VerseLibrary.dayNumber(
          DateTime(d.year, d.month, d.day + 1),
        );
        expect([day - before, after - day], [1, 1], reason: '$d');
      }
    });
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
    await t.ensureVisible(next); // pinned under the pages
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
    await t.ensureVisible(next); // pinned under the pages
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
    await t.ensureVisible(next); // pinned under the pages
    await t.pumpAndSettle();
    await t.tap(next);
    await t.pump();
    expect(shownId(t), dailyVerseIds[(i + 1) % dailyVerseIds.length]);
    // The page margin, as in Simple view (D56).
    expect(t.getTopLeft(find.byType(TodayVerseCard)).dx, closeTo(20, 1));
  });
}
