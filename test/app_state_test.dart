import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/state/app_state.dart';

void main() {
  Future<AppState> make(DateTime Function() clock) async {
    SharedPreferences.setMockInitialValues({});
    return AppState(await SharedPreferences.getInstance(), clock: clock);
  }

  test('rhythm appears after 3 active days, cards after a week', () async {
    var now = DateTime(2026, 12, 7, 9); // a Monday
    final s = await make(() => now);
    expect(s.showRhythm, isFalse);
    expect(s.showCards, isFalse);
    for (var d = 0; d < 3; d++) {
      s.markRead('2.${47 + d}');
      now = now.add(const Duration(days: 1));
    }
    expect(s.showRhythm, isTrue);
    expect(s.showCards, isFalse);
    now = DateTime(2026, 12, 14, 9);
    expect(s.showCards, isTrue);
  });

  test('the first week starts on install day, later weeks on Monday', () async {
    var now = DateTime(2026, 12, 9, 20); // Wednesday, install day
    final s = await make(() => now);
    s.markRead('2.58');
    // Nobody starts a week already behind (D23).
    expect(s.weekStart, DateTime(2026, 12, 9));
    expect(s.thisWeek(), [true, false, false, false, false, false, false]);
    expect(s.todayIndex, 0);
    now = DateTime(2026, 12, 18, 9); // Friday of the second week
    expect(s.weekStart, DateTime(2026, 12, 14));
    expect(s.todayIndex, 4);
  });

  // Review M2: where clocks change for daylight saving, two local midnights
  // can be 23 or 25 hours apart. Day counts must follow the calendar. The
  // check bites when the tests run in such a zone, for example
  // TZ=America/New_York flutter test test/app_state_test.dart; in India or
  // UTC it passes either way.
  test('the rhythm week follows the calendar across a clock change', () async {
    // US clocks go forward on Sun 14 Mar 2027 and back on Sun 7 Nov 2027.
    var now = DateTime(2027, 3, 10, 20); // Wednesday, install day
    final spring = await make(() => now);
    now = DateTime(2027, 3, 15, 9); // Monday, after the change
    spring.markRead('2.47');
    expect(spring.todayIndex, 5);
    expect(spring.thisWeek()[5], isTrue);
    expect(spring.thisWeek().where((d) => d).length, 1);

    now = DateTime(2027, 11, 3, 20); // Wednesday, install day
    final autumn = await make(() => now);
    now = DateTime(2027, 11, 8, 9); // Monday, after the change
    autumn.markRead('2.47');
    expect(autumn.todayIndex, 5);
    expect(autumn.thisWeek()[5], isTrue);
    expect(autumn.thisWeek()[4], isFalse);
    now = DateTime(2027, 11, 10, 9); // a week after install
    expect(autumn.showCards, isTrue);
  });

  test('text size cycles 1x to 1.75x and shows its level', () async {
    final s = await make(DateTime.now);
    expect(s.textScaleLabel, '1×');
    expect(s.simpleTextSize, 20);
    s.cycleTextSize();
    expect(s.textScaleLabel, '1.25×');
    s.cycleTextSize();
    s.cycleTextSize();
    expect(s.textScaleLabel, '1.75×');
    expect(s.simpleTextSize, 35);
    s.cycleTextSize();
    expect(s.textScaleLabel, '1×');
  });

  test('remembers the last verse and favourites', () async {
    final s = await make(DateTime.now);
    expect(s.lastVerseId, isNull);
    s.lastVerseId = '2.47';
    expect(s.lastVerseId, '2.47');
    s.toggleFavourite('2.47');
    expect(s.isFavourite('2.47'), isTrue);
    s.toggleFavourite('2.47');
    expect(s.favourites, isEmpty);
  });

  test('a damaged or future install date never breaks the app', () async {
    final now = DateTime(2026, 12, 10, 9);
    for (final bad in ['not a date', '2030-01-01']) {
      SharedPreferences.setMockInitialValues({'first_launch': bad});
      final prefs = await SharedPreferences.getInstance();
      final s = AppState(prefs, clock: () => now);
      expect(s.firstLaunch, DateTime(2026, 12, 10));
      expect(s.todayIndex, 0);
      expect(prefs.getString('first_launch'), '2026-12-10');
    }
  });

  test('a new day notifies once, the same day does not', () async {
    var now = DateTime(2026, 12, 10, 23);
    final s = await make(() => now);
    var calls = 0;
    s.addListener(() => calls++);
    s.refreshIfNewDay();
    expect(calls, 0);
    now = DateTime(2026, 12, 11, 6);
    s.refreshIfNewDay();
    s.refreshIfNewDay();
    expect(calls, 1);
  });
}
