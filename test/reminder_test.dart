// Daily reminder (D59): the plan backs off and stops, follows the settings,
// never cancels other notifications, and the Settings switch handles a
// refused permission.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/reminder/reminder.dart';
import 'package:shashwat/state/app_state.dart';

class FakeReminders implements ReminderPlatform {
  FakeReminders({this.allow = true});
  bool allow;
  final cancelled = <int>[];
  final planned = <int, ({DateTime at, String title, String body})>{};

  @override
  Future<bool> requestPermission() async => allow;
  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    planned.remove(id);
  }

  @override
  Future<void> schedule(
    int id,
    DateTime at, {
    required String title,
    required String body,
    required String action,
    required String channel,
    String? payload,
  }) async {
    planned[id] = (at: at, title: title, body: body);
    payloads[id] = payload;
  }

  final payloads = <int, String?>{};
  void Function(String payload)? tap;
  @override
  set onTap(void Function(String payload)? callback) => tap = callback;
}

void main() {
  final library = VerseLibrary.parse(File('data/gita.json').readAsStringSync());
  final now = DateTime(2026, 12, 13, 9);

  Future<AppState> state(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues({
      'first_launch': '2026-12-01',
      ...prefs,
    });
    return AppState(await SharedPreferences.getInstance(), clock: () => now);
  }

  test('plan: next 3 days, then every other day, then nothing', () {
    final t = reminderTimes(now, 7 * 60 + 30);
    expect(t.map((d) => d.day), [14, 15, 16, 18, 20]);
    expect(t.every((d) => d.hour == 7 && d.minute == 30), isTrue);
    // Month end rolls over.
    expect(
      reminderTimes(DateTime(2026, 12, 30, 22), 6 * 60).first,
      DateTime(2026, 12, 31, 6),
    );
  });

  test('time labels', () {
    expect(reminderTimeLabel(450, ContentLanguage.en), '7:30 AM');
    expect(reminderTimeLabel(450, ContentLanguage.bn), 'সকাল ৭:৩০');
    expect(reminderTimeLabel(1290, ContentLanguage.bn), 'রাত ৯:৩০');
    expect(reminderTimeLabel(450, ContentLanguage.hi), 'सुबह 7:30');
  });

  test('off: cancels only its own ids, plans nothing', () async {
    final fake = FakeReminders();
    final c = ReminderController(
      state: await state({}),
      library: library,
      platform: fake,
    );
    await c.sync();
    expect(fake.planned, isEmpty);
    expect(fake.cancelled, [7001, 7002, 7003, 7004, 7005]);
  });

  test('on: five reminders carrying each day\'s verse', () async {
    final fake = FakeReminders();
    final s = await state({'reminder_on': true, 'language': 'en'});
    final c = ReminderController(state: s, library: library, platform: fake);
    await c.sync();
    expect(fake.planned.length, 5);
    final first = fake.planned[7001]!;
    final verse = library.today(first.at);
    expect(first.title, 'Daily verse · ${verse.id}');
    expect(first.body, verse.translations['en']!['plain']);
    // Different days, different verses.
    expect(fake.planned[7002]!.title, isNot(first.title));
  });

  test('follows the language, time and switch', () async {
    final fake = FakeReminders();
    final s = await state({'reminder_on': true, 'language': 'en'});
    final c = ReminderController(state: s, library: library, platform: fake);
    await c.sync();
    s.language = ContentLanguage.bn;
    await c.sync();
    expect(fake.planned[7001]!.title, startsWith('আজকের শ্লোক · '));
    expect(fake.planned[7001]!.title, isNot(contains(RegExp('[0-9]'))));
    s.reminderMinutes = 20 * 60;
    await c.sync();
    expect(fake.planned[7001]!.at.hour, 20);
    s.reminderOn = false;
    await c.sync();
    expect(fake.planned, isEmpty);
  });

  for (final allow in [true, false]) {
    testWidgets('Settings switch, permission ${allow ? 'given' : 'refused'}', (
      t,
    ) async {
      final fake = FakeReminders(allow: allow);
      final s = await state({
        'mode': 'simple',
        'language': 'en',
        'swipe_hint_seen': true,
        'hints_seen': ['language', 'textSize'],
      });
      ReminderController.instance = ReminderController(
        state: s,
        library: library,
        platform: fake,
      );
      addTearDown(() => ReminderController.instance = null);
      await t.pumpWidget(ShashwatApp(state: s, library: library));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.settings_outlined).first);
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('reminder-switch')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(find.byKey(const ValueKey('reminder-switch')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('reminder-switch')));
      await t.pumpAndSettle();
      expect(s.reminderOn, allow);
      expect(
        find.byKey(const ValueKey('reminder-time')),
        findsNWidgets(allow ? 1 : 0),
      );
      expect(
        find.text(
          "Notifications are off for Shashwat. Turn them on in your phone's settings.",
        ),
        findsNWidgets(allow ? 0 : 1),
      );
    });
  }
}
