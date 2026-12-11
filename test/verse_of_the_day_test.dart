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
    final state = await startApp(t, Phone.normal, {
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
    expect(state.todayOffset, 1);
    expect(lib.byId(shown()), isNotNull);
  });
}
