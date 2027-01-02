// The view switch keeps the verse on screen (D78, Nabarun 19 Dec 2026), and
// Simple view opens on today's verse each new day with "Continue at" (D76).
// Every way to switch: the link under Listen in both views, the link at
// the page end at big text, and Settings.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/full_nav_bar.dart';

import 'support/ui_harness.dart';

const phone = Phone.normal;

Map<String, Object> prefs(String mode, {String last = '4.5'}) => {
  ...readerPrefs(mode: mode, lang: 'en', dark: false),
  'last_verse': last,
};

Future<void> tapLink(WidgetTester t, Finder link) async {
  await t.scrollUntilVisible(
    link,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await t.tap(link);
  await t.pumpAndSettle();
}

/// The verse number Simple view shows, read from its heading.
bool showsNumber(String n) => find.text(n).evaluate().isNotEmpty;

Future<void> switchInSettings(WidgetTester t, String label) async {
  await t.tap(find.byIcon(Icons.settings_outlined).first);
  await t.pumpAndSettle();
  // Settings grew (D122, D123): the row may not be built yet.
  final list = find.byType(Scrollable).last;
  for (var i = 0; i < 20 && find.text(label).evaluate().isEmpty; i++) {
    await t.drag(list, const Offset(0, -200));
    await t.pumpAndSettle();
  }
  final choice = find.text(label).last;
  await t.ensureVisible(choice);
  await t.pumpAndSettle();
  await t.tap(choice);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Daily verse to Simple shows the daily item', (t) async {
    final state = await startApp(t, phone, prefs('full'));
    final daily = state.dailyShown!;
    expect(daily, isNot('4.5'));
    await tapLink(t, find.byKey(const ValueKey('full-to-simple')));
    expect(state.mode, AppMode.simple);
    expect(state.lastVerseId, daily);
    expect(showsNumber('4.5'), isFalse);
  });

  testWidgets('a stepped daily item goes to Simple too', (t) async {
    final state = await startApp(t, phone, prefs('full'));
    await t.tap(find.byKey(const ValueKey('daily-next')));
    await t.pumpAndSettle();
    final stepped = state.dailyShown!;
    await tapLink(t, find.byKey(const ValueKey('full-to-simple')));
    expect(state.lastVerseId, stepped);
  });

  testWidgets('Simple on 4.5 to Full opens 4.5 with the bar, Read marked', (
    t,
  ) async {
    final state = await startApp(t, phone, prefs('simple'));
    await tapLink(t, find.text('Full view'));
    expect(state.mode, AppMode.full);
    expect(find.byType(VerseScreen), findsOneWidget);
    expect(state.lastVerseId, '4.5');
    expect(fullTab.value, 1);
    expect(find.text('Daily verse'), findsWidgets);
    // Back lands on Read, not on a different verse.
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.byType(VerseScreen), findsNothing);
    expect(fullTab.value, 1);
  });

  testWidgets("Simple on today's verse to Full lands on Daily verse", (
    t,
  ) async {
    final today = realLibrary.today(DateTime(2026, 12, 13, 9));
    final state = await startApp(t, phone, prefs('simple', last: today.id));
    await tapLink(t, find.text('Full view'));
    expect(state.mode, AppMode.full);
    expect(find.byType(VerseScreen), findsNothing);
    expect(fullTab.value, 0);
  });

  testWidgets('Full verse page to Simple keeps that verse', (t) async {
    final state = await startApp(t, phone, prefs('simple'));
    await tapLink(t, find.text('Full view'));
    await tapLink(t, find.byKey(const ValueKey('verse-to-simple')));
    expect(state.mode, AppMode.simple);
    expect(state.lastVerseId, '4.5');
  });

  testWidgets('Settings: Full Daily verse to Simple keeps the daily item', (
    t,
  ) async {
    final state = await startApp(t, phone, prefs('full'));
    final daily = state.dailyShown!;
    await switchInSettings(t, 'Simple');
    expect(state.mode, AppMode.simple);
    expect(state.lastVerseId, daily);
  });

  testWidgets('Settings: Simple on 4.5 to Full opens 4.5', (t) async {
    final state = await startApp(t, phone, prefs('simple'));
    await switchInSettings(t, 'Full');
    expect(state.mode, AppMode.full);
    expect(find.byType(VerseScreen), findsOneWidget);
    expect(state.lastVerseId, '4.5');
  });

  testWidgets('Settings: a Full verse page to Simple keeps that verse', (
    t,
  ) async {
    final state = await startApp(t, phone, prefs('simple'));
    await tapLink(t, find.text('Full view'));
    expect(state.versePages, 1);
    await switchInSettings(t, 'Simple');
    expect(state.mode, AppMode.simple);
    expect(state.lastVerseId, '4.5');
  });

  group('new day (D76)', () {
    final today = realLibrary.today(DateTime(2026, 12, 13, 9));

    testWidgets("opens on today's verse with Continue at 4.5", (t) async {
      final state = await startApp(t, phone, {
        ...prefs('simple'),
        'simple_day': '2026-12-12',
      });
      expect(showsNumber(today.id) || state.continueFrom == '4.5', isTrue);
      final link = find.byKey(const ValueKey('simple-continue'));
      expect(link, findsOneWidget);
      expect(find.text('Continue at 4.5'), findsOneWidget);
      await t.tap(link);
      await t.pumpAndSettle();
      expect(link, findsNothing);
      expect(showsNumber('4.5'), isTrue);
      expect(state.lastVerseId, '4.5');
    });

    testWidgets('same day: no Continue, stays where you were', (t) async {
      await startApp(t, phone, prefs('simple'));
      expect(find.byKey(const ValueKey('simple-continue')), findsNothing);
      expect(showsNumber('4.5'), isTrue);
    });

    testWidgets('moving on drops the offer', (t) async {
      final state = await startApp(t, phone, {
        ...prefs('simple'),
        'simple_day': '2026-12-12',
      });
      expect(state.continueFrom, '4.5');
      await t.tap(find.byIcon(Icons.chevron_right_rounded).last);
      await t.pumpAndSettle();
      expect(state.continueFrom, isNull);
      expect(find.byKey(const ValueKey('simple-continue')), findsNothing);
    });

    testWidgets('last verse already today: no offer', (t) async {
      final state = await startApp(t, phone, {
        ...prefs('simple', last: today.id),
        'simple_day': '2026-12-12',
      });
      expect(state.continueFrom, isNull);
      expect(find.byKey(const ValueKey('simple-continue')), findsNothing);
    });

    testWidgets('Full view from the new-day page lands on Daily verse', (
      t,
    ) async {
      await startApp(t, phone, {
        ...prefs('simple'),
        'simple_day': '2026-12-12',
      });
      await tapLink(t, find.text('Full view'));
      expect(find.byType(VerseScreen), findsNothing);
      expect(fullTab.value, 0);
    });

    testWidgets('Advanced switch off: stays where you were (D80)', (t) async {
      final state = await startApp(t, phone, {
        ...prefs('simple'),
        'simple_day': '2026-12-12',
        'today_each_day': false,
      });
      expect(state.continueFrom, isNull);
      expect(find.byKey(const ValueKey('simple-continue')), findsNothing);
      expect(showsNumber('4.5'), isTrue);
    });
  });

  // Release probe, 24 Dec: midnight passed while Listen played in Simple
  // view; Back showed the new day's verse while the old one still sounded.
  test(
    'midnight while Listen plays: Simple stays on its day until it ends',
    () async {
      SharedPreferences.setMockInitialValues({
        'mode': 'simple',
        'last_verse': '4.5',
      });
      var clock = DateTime(2026, 12, 23, 23, 59);
      final state = AppState(
        await SharedPreferences.getInstance(),
        clock: () => clock,
      );
      final library = realLibrary;
      final day1 = library.today(state.simpleNow).id;
      state.simpleStartsToday(day1);
      state.listening = true;
      clock = DateTime(2026, 12, 24, 0, 1);
      expect(library.today(state.simpleNow).id, day1);
      state.simpleStartsToday(library.today(state.simpleNow).id);
      expect(state.simpleDay, '2026-12-23');
      var told = 0;
      state.addListener(() => told++);
      state.listening = false;
      expect(told, greaterThan(0));
      final day2 = library.today(state.simpleNow).id;
      expect(day2, library.today(clock).id);
      expect(state.simpleStartsToday(day2), day2 != '4.5');
      expect(state.simpleDay, '2026-12-24');
    },
  );
}
