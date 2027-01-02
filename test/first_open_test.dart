// The first open asks only for the language, then shows today's verse in
// Simple view; a tip points at "Full view" once, from day 3 (D120).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/screens/welcome_screen.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/l10n_ext.dart';
import 'package:shashwat/widgets/language_picker.dart';
import 'package:shashwat/widgets/verse_frame.dart';

import 'support/ui_harness.dart';

final _tip = find.byKey(const ValueKey('hint-fullView'));
final _link = find.byType(ViewLink);

/// A reader the new first open started on [first], now on their 2nd open.
Map<String, Object> _started(
  String lang, {
  String first = '2026-12-11',
  int step = 0,
}) => {
  ...readerPrefs(mode: 'simple', lang: lang, dark: true, textStep: step),
  'first_launch': first,
  'full_view_tip': true,
  'hints_seen': <String>[],
  'opens': 2,
};

Future<void> _wait(WidgetTester t, int seconds) async {
  for (var i = 0; i < seconds; i++) {
    await t.pump(const Duration(seconds: 1));
  }
  await t.pump();
}

void main() {
  setUpAll(loadAppFonts);

  for (final phone in [Phone.tiny, Phone.small, Phone.normal, Phone.wide10]) {
    for (final l in ContentLanguage.values) {
      testWidgets('${phone.name}: one tap on ${l.name} opens today\'s verse', (
        t,
      ) async {
        final state = await startApp(t, phone, {'simple_day': '2026-12-12'});
        expect(find.byType(WelcomeScreen), findsOneWidget);
        expect(state.mode, isNull);
        final card = find.text(languageNames[l]!);
        expect(card, findsOneWidget);
        await t.ensureVisible(card);
        await t.pumpAndSettle();
        await t.tap(card);
        await t.pumpAndSettle();
        expect(state.language, l);
        expect(state.mode, AppMode.simple);
        expect(find.byType(SimpleHome), findsOneWidget);
        expect(find.byType(WelcomeScreen), findsNothing);
        final l10n = t.element(find.byType(SimpleHome)).l10n;
        expect(l10n.localeName, l.name);
        expect(find.text(l10n.todayLabel), findsOneWidget);
        expect(t.takeException(), isNull);
        // It is saved for the next open.
        final saved = AppState(await SharedPreferences.getInstance());
        expect((saved.language, saved.mode), (l, AppMode.simple));
      });
    }
  }

  testWidgets('each language is one button for a screen reader', (t) async {
    final semantics = t.ensureSemantics();
    await startApp(t, Phone.normal, {});
    for (final l in ContentLanguage.values) {
      final node = t.getSemantics(find.text(languageNames[l]!));
      expect(node.label, startsWith(languageNames[l]!));
      expect(node.flagsCollection.isButton, isTrue);
    }
    semantics.dispose();
  });

  for (final mode in ['simple', 'full']) {
    testWidgets('a reader from before keeps $mode and gets no new tip', (
      t,
    ) async {
      final state = await startApp(t, Phone.normal, {
        ...readerPrefs(mode: mode, lang: 'en', dark: true),
        'opens': 9,
      });
      expect(
        find.byType(mode == 'simple' ? SimpleHome : FullHome),
        findsOneWidget,
      );
      expect(state.tipsOn, isFalse);
      await _wait(t, 15);
      expect(_tip, findsNothing);
    });
  }

  testWidgets('no Full view tip on days 1 and 2', (t) async {
    for (final first in ['2026-12-13', '2026-12-12']) {
      await startApp(t, Phone.normal, {
        ..._started('en', first: first),
        'hints_seen': ['language', 'textSize'],
      });
      await _wait(t, 15);
      expect(_tip, findsNothing, reason: 'first opened $first');
    }
  });

  for (final phone in [Phone.tiny, Phone.normal, Phone.tablet10]) {
    for (final lang in ['en', 'hi', 'bn']) {
      testWidgets('${phone.name} $lang: the tip on day 3, above the buttons', (
        t,
      ) async {
        final state = await startApp(t, phone, _started(lang));
        await _wait(t, 5);
        expect(_tip, findsNothing, reason: 'quiet for the first 10 s');
        await _wait(t, 6);
        expect(_tip, findsOneWidget);
        final r = t.getRect(_tip);
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(phone.size.width));
        // It covers neither Listen nor the link it points at.
        final next = t.getRect(find.byType(BigButton).last);
        expect(r.bottom, lessThanOrEqualTo(next.top));
        expect(r.bottom, lessThan(t.getRect(_link).top));
        expect(t.takeException(), isNull);
        // Gone by itself, once only, and it opened nothing.
        await _wait(t, 13);
        expect(_tip, findsNothing);
        expect(state.mode, AppMode.simple);
        expect(state.hintSeen(HintKind.fullView), isTrue);
      });
    }
  }

  testWidgets('the link still works under the tip, and ends it', (t) async {
    final state = await startApp(t, Phone.normal, _started('en'));
    await _wait(t, 11);
    expect(_tip, findsOneWidget);
    await t.tap(_link);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(FullHome), findsOneWidget);
    expect(_tip, findsNothing);
    expect(state.activeHint, isNull);
    expect(state.hintPending(HintKind.fullView), isFalse);
    await _wait(t, 15);
  });

  testWidgets('who found Full view alone is never told about it', (t) async {
    final state = await startApp(t, Phone.normal, _started('en'));
    state.mode = AppMode.full;
    await t.pumpAndSettle();
    state.mode = AppMode.simple;
    await t.pumpAndSettle();
    expect(state.hintPending(HintKind.fullView), isFalse);
    await _wait(t, 25);
    expect(_tip, findsNothing);
  });

  for (final lang in ['en', 'bn']) {
    testWidgets('big text, $lang: the tip waits for the link to scroll in', (
      t,
    ) async {
      await startApp(t, Phone.small, {
        ..._started(lang, step: 3),
        'hints_seen': ['language', 'textSize'],
      });
      await _wait(t, 12);
      expect(_tip, findsNothing, reason: 'the link is at the page end');
      // The list learns its length as it goes, so the end can take a few drags.
      for (var i = 0; i < 5 && _tip.evaluate().isEmpty; i++) {
        await t.drag(find.byType(ListView).first, const Offset(0, -900));
        for (var f = 0; f < 30; f++) {
          await t.pump(const Duration(milliseconds: 100));
        }
      }
      expect(_tip, findsOneWidget);
      final r = t.getRect(_tip);
      expect(r.top, greaterThanOrEqualTo(0));
      expect(r.bottom, lessThanOrEqualTo(t.getRect(_link).top));
      expect(t.takeException(), isNull);
      // Turning the page takes the link away, and the tip with it.
      final top = t.getRect(find.byType(PageView)).topCenter;
      await t.flingFrom(
        top + const Offset(100, 12),
        const Offset(-250, 0),
        1500,
      );
      await _wait(t, 2);
      expect(_tip, findsNothing);
    });
  }

  testWidgets('an app left open since day 2 shows it on day 3, after a quiet '
      'start', (t) async {
    var now = DateTime(2026, 12, 12, 9);
    final state = await startApp(
      t,
      Phone.normal,
      _started('en'),
      clock: () => now,
    );
    await _wait(t, 11);
    expect(find.byKey(const ValueKey('hint-textSize')), findsOneWidget);
    await _wait(t, 13);
    expect(_tip, findsNothing);
    now = DateTime(2026, 12, 13, 9);
    state.refreshIfNewDay();
    await _wait(t, 5);
    expect(_tip, findsNothing);
    await _wait(t, 7);
    expect(_tip, findsOneWidget);
    await _wait(t, 13);
  });

  testWidgets('"Show tips" brings it back in Simple view only', (t) async {
    final state = await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: true),
    });
    state.tipsOn = true;
    expect(state.hintPending(HintKind.fullView), isFalse);
    state.mode = AppMode.simple;
    state.tipsOn = true;
    expect(state.hintPending(HintKind.fullView), isTrue);
    state.tipsOn = false;
    expect(state.tipsOn, isFalse);
    await t.pumpAndSettle();
  });
}
