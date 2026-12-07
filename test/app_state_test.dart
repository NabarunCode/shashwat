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

  test('this week starts on Monday and counts active days', () async {
    var now = DateTime(2026, 12, 9, 20); // Wednesday
    final s = await make(() => now);
    s.markRead('2.58');
    expect(s.thisWeek(), [false, false, true, false, false, false, false]);
    expect(s.todayIndex, 2);
  });

  test('simple text size cycles through 19, 21 and 24', () async {
    final s = await make(DateTime.now);
    expect(s.simpleTextSize, 21);
    s.cycleSimpleTextSize();
    expect(s.simpleTextSize, 24);
    s.cycleSimpleTextSize();
    expect(s.simpleTextSize, 19);
  });
}
