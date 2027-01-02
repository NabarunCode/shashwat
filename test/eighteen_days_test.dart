// D121: the Gita in 18 days. One chapter's key verses a day, started from
// Chapters, in both views; a missed day changes nothing.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/eighteen_days.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/screens/eighteen_days_screen.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/reading_controls.dart';

import 'gentle_picks_test.dart' show neverPicked;
import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

Finder key(String k) => find.byKey(ValueKey(k));

List<String> upTo(int day) => [
  for (var d = 1; d <= day; d++) ...dayVerseIds(d),
];

/// A reader with [done] whole days read; null: not started.
Map<String, Object> reader(
  String mode, {
  String lang = 'en',
  int? done,
  List<String> also = const [],
  bool on = true,
  int textStep = 0,
}) => {
  ...readerPrefs(mode: mode, lang: lang, dark: false, textStep: textStep),
  if (done != null) ...{
    'days18_on': on,
    'days18_read': [...upTo(done), ...also],
  },
};

Future<void> tap(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      f,
      120,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
  }
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> chapters(WidgetTester t, String mode) => tap(
  t,
  mode == 'full'
      ? find.byIcon(Icons.menu_book_outlined).first
      : key('simple-chapters'),
);

/// Simple home on today's verse.
Future<AppState> simpleToday(
  WidgetTester t,
  Map<String, Object> prefs, {
  Phone phone = Phone.normal,
}) async {
  final s = await startApp(t, phone, prefs);
  s.lastVerseId = realLibrary.today(s.now).id;
  await t.pumpAndSettle();
  return s;
}

void main() {
  setUpAll(loadAppFonts);

  test('each day: five gentle pages of its chapter, in order', () {
    expect(eighteenDays, hasLength(18));
    for (var d = 1; d <= 18; d++) {
      final verses = [for (final id in dayVerseIds(d)) realLibrary.byId(id)!];
      expect(verses, hasLength(5), reason: 'day $d');
      for (final (i, v) in verses.indexed) {
        expect(v.chapter, d);
        final group = realLibrary.groupOf(v);
        expect(group.first.id, v.id, reason: '${v.id} starts its page');
        expect(
          {for (final g in group) g.id}.intersection(neverPicked),
          isEmpty,
        );
        if (i > 0) expect(v.order, greaterThan(verses[i - 1].order));
      }
      expect(File(dayPicture(d)).existsSync(), isTrue);
      expect(dayPictureId(d), startsWith('$d.'));
      for (final lang in ContentLanguage.values) {
        final intro = dayIntro(d, lang);
        expect(intro.length, inInclusiveRange(120, 330), reason: '$d $lang');
        expect(intro, isNot(contains('\u2014')));
      }
    }
    expect({
      for (var d = 1; d <= 18; d++) dayIntro(d, ContentLanguage.bn),
    }, hasLength(18));
  });

  for (final mode in ['simple', 'full']) {
    testWidgets('$mode: nothing on the home screen until it starts', (t) async {
      await startApp(t, Phone.normal, reader(mode));
      expect(key('day-button'), findsNothing);
      await chapters(t, mode);
      await tap(t, key('days-card'));
      expect(t.widget<DayScreen>(find.byType(DayScreen)).day, 1);
      expect(key('full-nav'), mode == 'full' ? findsOneWidget : findsNothing);
      // Back to Chapters, where the card is now one row with the day.
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.textContaining('Day 1 of 18'), findsOneWidget);
    });

    testWidgets('$mode: a whole day, to the next one', (t) async {
      final s = mode == 'simple'
          ? await simpleToday(t, reader(mode, done: 3))
          : await startApp(t, Phone.normal, reader(mode, done: 3));
      expect(find.text('Day 4 of 18'), findsOneWidget);
      await tap(t, key('day-button'));
      await tap(t, key('day-verse-4.7'));
      // Next walks the day's own verses, not the chapter.
      for (final id in ['4.11', '4.18', '4.24', '4.38']) {
        await t.tap(find.byType(BigButton).last);
        await t.pumpAndSettle();
        expect(find.text(id), findsWidgets, reason: id);
      }
      expect(s.daysDone, {1, 2, 3}, reason: '4.38 is not read yet');
      expect(key('day-done'), findsNothing);
      // The day ends here: no step into the rest of the chapter.
      expect(t.widget<BigButton>(find.byType(BigButton).last).onTap, isNull);
      await t.pump(const Duration(seconds: 9));
      await t.pumpAndSettle();
      expect(s.daysDone, {1, 2, 3, 4});
      await tap(t, key('day-done'));
      expect(t.widget<DayScreen>(find.byType(DayScreen)).day, 5);
      // Back is the home screen, not a trail of days.
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.byType(DayScreen), findsNothing);
      expect(find.byType(VerseScreen), findsNothing);
    });

    testWidgets('$mode: the last day ends on the whole wheel', (t) async {
      await startApp(t, Phone.normal, reader(mode, done: 18));
      // Finished: the home screen is as before the start.
      expect(key('day-button'), findsNothing);
      t
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute<void>(builder: (_) => const DayScreen(day: 18)),
          );
      await t.pumpAndSettle();
      await tap(t, key('day-verse-18.78'));
      await tap(t, key('day-done'));
      expect(find.byType(DaysFinishedScreen), findsOneWidget);
      var shared = '';
      final before = ShareVerseButton.sender;
      ShareVerseButton.sender = (_, caption) async => shared = caption;
      addTearDown(() => ShareVerseButton.sender = before);
      await t.runAsync(() async {
        await t.tap(key('days-share'));
        await Future<void>.delayed(const Duration(seconds: 1));
      });
      await t.pumpAndSettle();
      expect(shared, contains('The Gita in 18 days'));
      await tap(t, key('days-every-verse'));
      expect(find.text('1.1'), findsWidgets);
    });
  }

  testWidgets('weeks later the same day waits, with every day kept', (t) async {
    final s = await startApp(
      t,
      Phone.normal,
      reader('full', done: 3, also: ['4.7']),
      clock: () => DateTime(2027, 2, 20, 9),
    );
    expect(find.text('Day 4 of 18'), findsOneWidget);
    expect(s.daysDone, {1, 2, 3});
    expect(s.daysRead, contains('4.7'));
  });

  testWidgets('verses read before the start do not count', (t) async {
    final s = await startApp(t, Phone.normal, {
      ...reader('full'),
      'read_verses': upTo(18),
    });
    s.markRead('1.1');
    expect(s.daysRead, isEmpty);
    s.daysOn = true;
    expect(s.daysCurrent, 1);
    s.markRead('1.1');
    expect(s.daysRead, {'1.1'});
  });

  testWidgets('Stop for now takes it off the home screen and keeps the days', (
    t,
  ) async {
    final s = await startApp(t, Phone.normal, reader('full', done: 3));
    await tap(t, key('day-button'));
    await tap(t, key('days-all'));
    await t.scrollUntilVisible(
      key('days-stop'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(AllDaysScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(t, key('days-stop'));
    expect(key('day-button'), findsNothing);
    expect(s.daysDone, {1, 2, 3});
    // Coming back from Chapters carries on at day 4.
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    await chapters(t, 'full');
    await tap(t, key('days-card'));
    expect(t.widget<DayScreen>(find.byType(DayScreen)).day, 4);
    expect(s.daysOn, isTrue);
  });

  testWidgets('start again from day 1 after the end', (t) async {
    final s = await startApp(t, Phone.normal, reader('simple', done: 18));
    await chapters(t, 'simple');
    await tap(t, key('days-card'));
    await t.scrollUntilVisible(
      key('days-again'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(AllDaysScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(t, key('days-again'));
    expect(s.daysDone, isEmpty);
    expect(t.widget<DayScreen>(find.byType(DayScreen)).day, 1);
  });

  testWidgets('a new morning in Simple: the day, and Continue when it leads '
      'elsewhere', (t) async {
    for (final (last, shown) in [('4.11', false), ('9.5', true)]) {
      final s = await startApp(t, Phone.small, {
        ...reader('simple', done: 3),
        'last_verse': last,
        'simple_day': '2026-12-12',
      });
      expect(key('day-button'), findsOneWidget);
      expect(
        key('simple-continue'),
        shown ? findsOneWidget : findsNothing,
        reason: last,
      );
      // Picking the very verse last read opens it, not today's.
      if (shown) continue;
      await tap(t, key('day-button'));
      await tap(t, key('day-verse-4.11'));
      expect(s.continueFrom, isNull);
      expect(find.text('4.11'), findsOneWidget);
    }
  });

  for (final mode in ['simple', 'full']) {
    testWidgets('$mode: Listen to day 4 plays its verses, switch off', (
      t,
    ) async {
      final tmp = Directory.systemTemp.createTempSync('days');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final ids = dayVerseIds(4);
      final fetcher = FakeFetcher(
        serverFiles([
          for (final id in [...ids, '4.8', '4.9', '4.10']) ...[
            verseFile('sa-spoken', id),
            verseFile('en', id),
          ],
        ]),
      );
      final listen = ListenController(
        store: AudioStore(root: tmp, fetcher: fetcher),
        backend: FakeBackend(verseLength: const Duration(milliseconds: 40)),
        chapterVerseIds: (_) => ['4.7', '4.8', '4.9', '4.10', '4.11'],
      );
      final s = await startApp(t, Phone.normal, {
        ...reader(mode, done: 3),
        'listen_continuously': false,
      }, listen: listen);
      t
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute<void>(builder: (_) => const DayScreen(day: 4)),
          );
      await t.pumpAndSettle();
      await t.tap(key('day-listen'));
      for (var i = 0; i < 400 && !s.daysDone.contains(4); i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(s.daysDone, contains(4));
      expect(s.readVerses, isNot(contains('4.8')));
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(listen.status, ListenStatus.idle);
      expect(find.text('4.38'), findsWidgets);
    });
  }

  for (final phone in [
    Phone.small,
    Phone.tiny,
    Phone.normal,
    Phone.tablet10,
    Phone.wide10,
    Phone.wide7,
  ]) {
    testWidgets('fits on ${phone.name}, every language and view', (t) async {
      for (final lang in ['en', 'hi', 'bn']) {
        for (final (mode, step) in [('simple', 3), ('full', 0)]) {
          await startApp(
            t,
            phone,
            reader(mode, lang: lang, done: 3, textStep: step),
          );
          final nav = t.state<NavigatorState>(find.byType(Navigator).first);
          for (final page in [
            const DayScreen(day: 4),
            const DayScreen(day: 1),
            const AllDaysScreen(),
            const DaysFinishedScreen(),
          ]) {
            nav.push(MaterialPageRoute<void>(builder: (_) => page));
            await t.pumpAndSettle();
            expect(t.takeException(), isNull, reason: '$lang $mode $page');
            nav.pop();
            await t.pumpAndSettle();
          }
          await chapters(t, mode);
          expect(t.takeException(), isNull, reason: '$lang $mode chapters');
        }
        await startApp(t, phone, reader('simple', lang: lang, textStep: 3));
        await chapters(t, 'simple');
        expect(t.takeException(), isNull, reason: '$lang card');
      }
    });
  }
}
