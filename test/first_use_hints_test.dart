// First-use hints and pinch to resize text (D41).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/advanced_screen.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/language_picker.dart';
import 'package:shashwat/widgets/reading_controls.dart';

import 'support/ui_harness.dart';

final _size = find.byKey(const ValueKey('hint-textSize'));
final _lang = find.byKey(const ValueKey('hint-language'));

/// A reader with no hints seen yet, on their [opens]th open.
Map<String, Object> _fresh(String mode, String lang, int opens) => {
  ...readerPrefs(mode: mode, lang: lang, dark: true),
  'hints_seen': <String>[],
  'opens': opens,
};

Future<void> _wait(WidgetTester t, int seconds) async {
  for (var i = 0; i < seconds; i++) {
    await t.pump(const Duration(seconds: 1));
  }
  await t.pump();
}

/// Two fingers on the middle of the pager, moving apart by [spread] each.
Future<void> _pinch(WidgetTester t, double spread) async {
  final c = t.getCenter(find.byType(PageView));
  final a = await t.startGesture(c - const Offset(0, 60), pointer: 7);
  final b = await t.startGesture(c + const Offset(0, 60), pointer: 8);
  await t.pump();
  // Small moves, as real fingers report them.
  final n = (spread.abs() / 2).ceil();
  for (var i = 1; i <= n; i++) {
    final d = spread / n;
    await a.moveBy(Offset(0, -d));
    await b.moveBy(Offset(0, d));
    await t.pump(const Duration(milliseconds: 16));
  }
  await a.up();
  await b.up();
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Simple, first open: text size hint after 10 s, once', (t) async {
    final state = await startApp(t, Phone.small, _fresh('simple', 'en', 1));
    await _wait(t, 5);
    expect(_size, findsNothing, reason: 'quiet for the first 10 s');
    await _wait(t, 6);
    expect(_size, findsOneWidget);
    expect(_lang, findsNothing, reason: 'one hint at a time');
    // The bubble stays on screen and under the header.
    final r = t.getRect(_size);
    expect(r.left, greaterThanOrEqualTo(0));
    expect(r.right, lessThanOrEqualTo(Phone.small.size.width));
    // Using the button hides it for good.
    await t.tap(find.byType(TextSizeButton));
    await t.pump();
    expect(_size, findsNothing);
    expect(state.hintSeen(HintKind.textSize), isTrue);
    // No second hint in the same open.
    await _wait(t, 30);
    expect(_lang, findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('Full, first open: no hints at all', (t) async {
    await startApp(t, Phone.normal, _fresh('full', 'en', 1));
    await _wait(t, 15);
    expect(_size, findsNothing);
    expect(_lang, findsNothing);
  });

  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets(
      'Full $lang, second open: language hint, never opens the sheet',
      (t) async {
        await startApp(t, Phone.small, _fresh('full', lang, 2));
        await _wait(t, 11);
        expect(_lang, findsOneWidget);
        final r = t.getRect(_lang);
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(Phone.small.size.width));
        // It goes by itself after 12 s; nothing opened.
        await _wait(t, 13);
        expect(_lang, findsNothing);
        expect(find.byType(BottomSheet), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('tapping the bubble hides it', (t) async {
    await startApp(t, Phone.normal, _fresh('full', 'en', 2));
    await _wait(t, 11);
    await t.tap(_lang);
    await t.pump();
    expect(_lang, findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('no hints while listening', (t) async {
    final state = await startApp(t, Phone.normal, _fresh('full', 'en', 2));
    state.listening = true;
    await _wait(t, 15);
    expect(_lang, findsNothing);
    state.listening = false;
    await _wait(t, 2);
    expect(_lang, findsOneWidget);
    await _wait(t, 13);
  });

  testWidgets('Settings "Show tips" switch brings every hint back (D48)', (
    t,
  ) async {
    final state = await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: true),
      'opens': 4,
    });
    await t.tap(find.byType(SettingsButton));
    await t.pumpAndSettle();
    // D80: the switch lives in Settings > Advanced.
    final advanced = find.byKey(const ValueKey('advanced'));
    await t.scrollUntilVisible(advanced, 200);
    // Settings grew again (D123): bring the row fully on screen.
    await t.ensureVisible(advanced);
    await t.pumpAndSettle();
    await t.tap(advanced);
    await t.pumpAndSettle();
    final row = find.byKey(const ValueKey('show-tips'));
    await t.scrollUntilVisible(row, 200);
    expect(state.tipsOn, isFalse);
    // Settings grew (daily reminder, D56): bring the row fully on screen.
    await t.ensureVisible(row);
    await t.pumpAndSettle();
    await t.tap(row);
    await t.pumpAndSettle();
    expect(state.swipeHintSeen, isFalse);
    expect(state.hintSeen(HintKind.language), isFalse);
    expect(state.hintSeen(HintKind.textSize), isFalse);
    expect(state.tipsOn, isTrue);
    expect(find.byType(AdvancedScreen), findsOneWidget);
    // Off again marks every tip seen.
    await t.tap(row);
    await t.pumpAndSettle();
    expect(state.swipeHintSeen, isTrue);
    expect(state.tipsOn, isFalse);
  });

  group('pinch to resize', () {
    for (final mode in ['simple', 'full']) {
      testWidgets('$mode: spread grows, pinch shrinks, page stays', (t) async {
        final state = await startApp(t, Phone.normal, {
          ...readerPrefs(mode: mode, lang: 'en', dark: true),
          'text_step': 1,
        });
        if (mode == 'full') {
          final open = find.byKey(const ValueKey('daily-passage'));
          await t.ensureVisible(open);
          await t.pumpAndSettle();
          await t.tap(open);
          await t.pumpAndSettle();
        }
        final before = state.lastVerseId;
        await _pinch(t, 20);
        expect(state.textStep, 2);
        expect(state.hintSeen(HintKind.textSize), isTrue);
        // A big spread stops at 1.75×, never wraps to 1×.
        await _pinch(t, 200);
        expect(state.textStep, AppState.textScales.length - 1);
        await _pinch(t, -14);
        expect(state.textStep, AppState.textScales.length - 2);
        expect(state.lastVerseId, before, reason: 'pinch never turns the page');
        expect(find.textContaining(state.textScaleLabel), findsWidgets);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('one finger still swipes', (t) async {
      final state = await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'simple', lang: 'en', dark: true),
      );
      final step = state.textStep;
      final before = state.lastVerseId;
      await t.fling(find.byType(PageView), const Offset(-300, 0), 1500);
      await t.pumpAndSettle();
      expect(state.lastVerseId, isNot(before));
      expect(state.textStep, step);
    });
  });
}
