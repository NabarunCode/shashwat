// D118: on a festival's day a small card greets above the verse of the day, in
// both views and every language, until it is closed.
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/festivals.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/region.dart';
import 'package:shashwat/l10n/app_localizations.dart';
import 'package:shashwat/screens/simple_home.dart';

import 'gentle_picks_test.dart' show neverPicked;
import 'support/ui_harness.dart';

const wide = Phone('store', Size(412, 892), 1);

Map<String, Object> prefs(
  String mode,
  String lang, {
  String last = '4.5',
  int textStep = 0,
}) => {
  ...readerPrefs(mode: mode, lang: lang, dark: false, textStep: textStep),
  'last_verse': last,
  'simple_day': '2027-01-01',
};

AppLocalizations words(String lang) => lookupAppLocalizations(Locale(lang));

void main() {
  setUpAll(loadAppFonts);
  setUp(() => inIndia = () => true);
  tearDown(() => inIndia = defaultInIndia);

  Iterable<DateTime> days() sync* {
    for (
      var d = DateTime(2027, 1, 1);
      d.year * 10000 + d.month * 100 + d.day <= lastFestivalDay;
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      yield d;
    }
  }

  test('every festival has a gentle, single verse and a bundled picture', () {
    for (final f in Festival.values) {
      final v = realLibrary.byId(f.verseId)!;
      expect(realLibrary.groupOf(v), [v], reason: f.name);
      expect(neverPicked, isNot(contains(f.verseId)), reason: f.name);
      expect(File(f.art).existsSync(), isTrue, reason: f.art);
      for (final lang in ContentLanguage.values) {
        final plain = v.translations[lang.name]!['plain']!;
        expect(plain, contains(f.quote(plain)));
        expect(f.quote(plain).length, lessThan(190), reason: f.name);
        expect(f.greeting(words(lang.name)), isNotEmpty);
      }
    }
  });

  test('the dates: each festival once a year, in the right season', () {
    const months = {
      Festival.netaji: [1],
      Festival.republic: [1],
      Festival.saraswati: [1, 2],
      Festival.shivaratri: [2, 3],
      Festival.holi: [3],
      Festival.ramnavami: [3, 4],
      Festival.janmashtami: [8, 9],
      Festival.durgapuja: [9, 10],
      Festival.vijaya: [9, 10],
      Festival.diwali: [10, 11],
      Festival.gita: [11, 12],
    };
    final seen = <(int, Festival)>{};
    for (final d in days()) {
      final f = festivalOn(d);
      if (f == null) continue;
      expect(months[f], contains(d.month), reason: '$f $d');
      expect(seen.add((d.year, f)), isTrue, reason: '$f twice in ${d.year}');
    }
    expect(seen.where((x) => x.$1 == 2027), hasLength(11));
    expect(seen.where((x) => x.$1 == 2028), hasLength(11));
    // Ram Navami 2029 is left out: the calendars disagree.
    expect(seen.where((x) => x.$1 == 2029), hasLength(10));
    expect(festivalOn(DateTime(2027, 1, 23)), Festival.netaji);
    expect(festivalOn(DateTime(2027, 1, 26, 23, 59)), Festival.republic);
    expect(festivalOn(DateTime(2031, 1, 26)), Festival.republic);
    expect(festivalOn(DateTime(2031, 3, 9)), isNull);
  });

  test("India's national days stay in India; the festivals go everywhere", () {
    inIndia = () => false;
    expect(festivalOn(DateTime(2027, 1, 23)), isNull);
    expect(festivalOn(DateTime(2027, 1, 26)), isNull);
    expect(festivalOn(DateTime(2027, 10, 29)), Festival.diwali);
  });

  test('a quoted sentence is the one about the day, in every language', () {
    const about = {
      Festival.shivaratri: ['Shiva', 'शंकर', 'শংকর'],
      Festival.ramnavami: ['Rama', 'राम', 'রাম'],
      Festival.holi: ['spring', 'वसंत', 'বসন্ত'],
      Festival.saraswati: ['wisdom', 'ज्ञान', 'জ্ঞান'],
    };
    for (final MapEntry(key: f, value: words) in about.entries) {
      for (final (i, lang) in ['en', 'hi', 'bn'].indexed) {
        final quote = f.quote(
          realLibrary.byId(f.verseId)!.translations[lang]!['plain']!,
        );
        expect(quote, contains(words[i]), reason: '$f $lang');
      }
    }
  });

  final card = find.byKey(const ValueKey('festival-card'));
  final close = find.byKey(const ValueKey('festival-close'));
  DateTime republicDay() => DateTime(2027, 1, 26, 9);

  for (final mode in ['simple', 'full']) {
    for (final lang in ['en', 'hi', 'bn']) {
      testWidgets('$mode, $lang: the card sits above the usual verse', (
        t,
      ) async {
        await startApp(t, wide, prefs(mode, lang), clock: republicDay);
        final l = words(lang);
        expect(find.text(l.greetRepublicDay), findsOneWidget);
        final usual = realLibrary.today(republicDay());
        expect(
          t.getRect(card).bottom,
          lessThan(t.getRect(find.byType(VerseHeading)).top),
        );
        expect(
          t.widget<VerseHeading>(find.byType(VerseHeading)).favouriteId,
          usual.id,
        );
        expect(t.getSize(close).shortestSide, greaterThanOrEqualTo(48));
      });
    }

    testWidgets('$mode: closed, it stays closed that day and the next '
        'festival shows again', (t) async {
      final before = prefs(mode, 'en');
      final state = await startApp(t, wide, before, clock: republicDay);
      await t.tap(close);
      await t.pumpAndSettle();
      expect(card, findsNothing);
      expect(t.getRect(find.byType(VerseHeading)).top, lessThan(140));
      expect(state.festivalClosed(republicDay()), isTrue);
      final saved = {...before, 'festival_closed': '2027-01-26'};
      await startApp(t, wide, saved, clock: republicDay);
      expect(card, findsNothing);
      await startApp(t, wide, saved, clock: () => DateTime(2027, 2, 11, 9));
      expect(card, findsOneWidget);
    });

    testWidgets('$mode: a tap opens the verse it quotes', (t) async {
      final state = await startApp(
        t,
        wide,
        prefs(mode, 'en'),
        clock: republicDay,
      );
      await t.tap(find.text('Verse 6.32'));
      await t.pumpAndSettle();
      expect(state.lastVerseId, '6.32');
      expect(
        t.widgetList<VerseHeading>(find.byType(VerseHeading)).last.favouriteId,
        '6.32',
      );
      expect(card, findsNothing);
    });

    testWidgets('$mode: no card the next day', (t) async {
      await startApp(
        t,
        wide,
        prefs(mode, 'en'),
        clock: () => DateTime(2027, 1, 27, 9),
      );
      expect(card, findsNothing);
      expect(t.takeException(), isNull);
    });

    for (final (phone, step) in [
      (Phone.small, 3),
      (Phone.tiny, 0),
      (Phone.tablet7, 0),
      (const Phone('tablet10', Size(1280, 720), 1), 3),
    ]) {
      testWidgets('$mode: every greeting fits on ${phone.name}', (t) async {
        for (final (day, lang) in [
          (DateTime(2027, 2, 11, 9), 'hi'),
          (DateTime(2027, 10, 10, 9), 'bn'),
          (DateTime(2027, 12, 9, 9), 'en'),
        ]) {
          await startApp(
            t,
            phone,
            prefs(mode, lang, textStep: step),
            clock: () => day,
          );
          expect(card, findsOneWidget);
          expect(t.takeException(), isNull);
          expect(t.getRect(card).right, lessThanOrEqualTo(phone.size.width));
        }
      });
    }
  }

  testWidgets('Full: a step to another day leaves the card behind', (t) async {
    await startApp(t, wide, prefs('full', 'en'), clock: republicDay);
    await t.tap(find.byKey(const ValueKey('daily-next')));
    await t.pumpAndSettle();
    expect(card, findsNothing);
    await t.tap(find.byKey(const ValueKey('daily-previous')));
    await t.pumpAndSettle();
    expect(card, findsOneWidget);
  });

  testWidgets('Simple, opening where the reader left off: the card still '
      'shows', (t) async {
    final state = await startApp(t, wide, {
      ...prefs('simple', 'en'),
      'today_each_day': false,
    }, clock: republicDay);
    expect(state.todayEachDay, isFalse);
    expect(card, findsOneWidget);
  });

  testWidgets('closing folds the card away, at once without animations', (
    t,
  ) async {
    await startApp(t, wide, prefs('simple', 'en'), clock: republicDay);
    double top() => t.getRect(find.byType(VerseHeading)).top;
    final open = top();
    await t.tap(close);
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    final middle = top();
    await t.pumpAndSettle();
    expect(middle, inExclusiveRange(top(), open));

    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await startApp(t, wide, prefs('simple', 'en'), clock: republicDay);
    await t.tap(close);
    await t.pump();
    await t.pump();
    final after = top();
    await t.pumpAndSettle();
    expect(top(), after);
  });
}
