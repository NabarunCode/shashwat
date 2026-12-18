// What the emulator test does, screen by screen. Shared so the same steps can
// run on an Android emulator (integration_test/app_test.dart) and, for a quick
// check of the steps themselves, as a plain widget test.
//
// Each scenario starts the real app with saved settings (mode, language,
// theme), walks through it, takes a screenshot at each step and checks:
// - no layout errors (text overflowing its box fails the test on its own);
// - the screen does not jump: the picture and the buttons stay at the same
//   height while you move between verses, single or grouped (1.26 to 1.30).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/l10n/app_localizations.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/picture_card.dart';

typedef Shoot = Future<void> Function(WidgetTester tester, String name);
typedef Prepare = Future<void> Function(WidgetTester tester);

/// A Wednesday in September: the longest English date ("Wednesday,
/// 30 September"), to catch the header date wrapping.
final testNow = DateTime(2026, 9, 30, 9);

/// First launch on [testNow] makes today's verse 2.11 (D23). Simple mode
/// scenarios reopen at 1.1, so Next walks through the groups 1.2 to 1.3,
/// 1.4 to 1.6 and 1.7 to 1.9.
const day0 = '2026-09-30';

/// First launch 31 days earlier makes today's verse the group 2.42 to 2.44.
/// Simple mode scenarios reopen at the group 1.26 to 1.30.
const day1 = '2026-08-30';

void defineScenarios({
  required Future<VerseLibrary> Function() library,
  required Shoot shoot,
  Prepare? prepare,
}) {
  Future<AppLocalizations> start(
    WidgetTester tester,
    Map<String, Object> prefs,
  ) async {
    if (prepare != null) await prepare(tester);
    SharedPreferences.setMockInitialValues({
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
      ...prefs,
    });
    final state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => testNow,
    );
    await tester.pumpWidget(
      ShashwatApp(state: state, library: await library()),
    );
    await tester.pumpAndSettle();
    return AppLocalizations.of(tester.element(find.byType(Scaffold).first));
  }

  Rect? rectOf(WidgetTester tester, Finder f) =>
      f.evaluate().isEmpty ? null : tester.getRect(f.first);

  /// Records where [finders] are on screen, to compare between verses.
  Map<String, Rect?> layout(WidgetTester tester, Map<String, Finder> finders) =>
      {for (final e in finders.entries) e.key: rectOf(tester, e.value)};

  void compare(
    List<String> problems,
    String step,
    Map<String, Rect?> first,
    Map<String, Rect?> now,
  ) {
    for (final key in first.keys) {
      final a = first[key], b = now[key];
      if (a == null || b == null) continue;
      if ((a.top - b.top).abs() > 0.5 || (a.height - b.height).abs() > 0.5) {
        problems.add(
          '$step: $key moved from y=${a.top.toStringAsFixed(1)} '
          'h=${a.height.toStringAsFixed(1)} to y=${b.top.toStringAsFixed(1)} '
          'h=${b.height.toStringAsFixed(1)}',
        );
      }
    }
  }

  Future<void> scrollBy(WidgetTester tester, double dy) async {
    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 6; i++) {
      await tester.drag(list, Offset(0, dy));
      await tester.pumpAndSettle();
    }
  }

  Future<void> scrollToEnd(WidgetTester tester) => scrollBy(tester, -600);
  Future<void> scrollToTop(WidgetTester tester) => scrollBy(tester, 600);

  /// Scrolls [f] fully into view (not under the bottom bar), then taps it.
  Future<void> tapVisible(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  // Welcome ----------------------------------------------------------------

  for (final theme in ['light', 'dark']) {
    testWidgets('welcome, $theme, then choose Simple', (tester) async {
      final l10n = await start(tester, {'first_launch': day0, 'theme': theme});
      await shoot(tester, 'welcome-$theme');
      await tester.tap(find.text(l10n.welcomeSimpleTitle));
      await tester.pumpAndSettle();
      expect(find.byTooltip(l10n.nextVerse), findsOneWidget);
    });
  }

  // Simple mode ------------------------------------------------------------

  for (final lang in ['en', 'bn', 'hi']) {
    for (final theme in ['light', 'dark']) {
      if (lang == 'hi' && theme == 'dark') continue;
      final tag = 'simple-$lang-$theme';
      testWidgets(tag, (tester) async {
        final l10n = await start(tester, {
          'first_launch': day0,
          'last_verse': '1.1',
          'mode': 'simple',
          'language': lang,
          'theme': theme,
        });
        final watch = {
          'picture': find.byType(PictureCard),
          'Listen button': find.byIcon(Icons.headphones_outlined),
          'Next button': find.byTooltip(l10n.nextVerse),
        };
        final problems = <String>[];
        final first = layout(tester, watch);
        await shoot(tester, '$tag-1-today');
        for (var i = 2; i <= 5; i++) {
          await tester.tap(find.byTooltip(l10n.nextVerse));
          await tester.pumpAndSettle();
          await shoot(tester, '$tag-$i-next');
          compare(problems, 'Next x${i - 1}', first, layout(tester, watch));
        }
        await scrollToEnd(tester);
        await shoot(tester, '$tag-6-scrolled-to-end');
        expect(problems, isEmpty, reason: 'The screen jumped between verses');
      });
    }
  }

  // 'full_sanskrit' opens the whole Sanskrit verse ("Show full verse"), the
  // longest screen: five verses of Sanskrit in the biggest text.
  for (final lang in ['en', 'bn']) {
    for (final open in [false, true]) {
      final tag = 'simple-$lang-group-bigtext${open ? '-sanskrit-open' : ''}';
      testWidgets(tag, (tester) async {
        final l10n = await start(tester, {
          'first_launch': day1,
          'last_verse': '1.26',
          'mode': 'simple',
          'language': lang,
          'theme': 'dark',
          'simple_text_step': 2,
          'full_sanskrit': open,
        });
        final watch = {
          'picture': find.byType(PictureCard),
          'Listen button': find.byIcon(Icons.headphones_outlined),
        };
        final problems = <String>[];
        final group = layout(tester, watch);
        await shoot(tester, '$tag-1');
        await tester.tap(find.byTooltip(l10n.nextVerse));
        await tester.pumpAndSettle();
        await shoot(tester, '$tag-2-next');
        compare(problems, 'Group to next verse', group, layout(tester, watch));
        await scrollToEnd(tester);
        await shoot(tester, '$tag-3-scrolled-to-end');
        expect(problems, isEmpty, reason: 'The screen jumped between verses');
      });
    }
  }

  // Full mode --------------------------------------------------------------

  for (final lang in ['en', 'bn']) {
    for (final theme in ['light', 'dark']) {
      final tag = 'full-$lang-$theme';
      testWidgets(tag, (tester) async {
        final l10n = await start(tester, {
          'first_launch': day0,
          'mode': 'full',
          'language': lang,
          'theme': theme,
          'reveal_all': true,
          'active_days': ['2026-09-28', '2026-09-29'],
        });
        await shoot(tester, '$tag-1-home');
        await scrollToEnd(tester);
        await shoot(tester, '$tag-2-home-scrolled');

        // Open today's verse, then walk to the next ones.
        final read = find.byKey(const ValueKey('daily-passage'));
        await scrollToTop(tester);
        await tapVisible(tester, read);
        final watch = {
          'picture': find.byType(PictureCard),
          'Next button': find.byTooltip(l10n.nextVerse),
          'Listen button': find.byIcon(Icons.headphones_outlined),
        };
        final problems = <String>[];
        final first = layout(tester, watch);
        await shoot(tester, '$tag-3-verse');
        for (var i = 1; i <= 3; i++) {
          await tester.tap(find.byTooltip(l10n.nextVerse));
          await tester.pumpAndSettle();
          await shoot(tester, '$tag-${3 + i}-verse-next');
          compare(
            problems,
            'Verse screen, Next x$i',
            first,
            layout(tester, watch),
          );
        }
        await scrollToEnd(tester);
        await shoot(tester, '$tag-7-verse-scrolled');
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Read tab, then Settings.
        await tester.tap(find.text(l10n.navRead).last);
        await tester.pumpAndSettle();
        await shoot(tester, '$tag-8-read');
        await tester.tap(find.text(l10n.navToday).last);
        await tester.pumpAndSettle();
        await scrollToTop(tester);
        await tester.tap(find.byTooltip(l10n.settings).first);
        await tester.pumpAndSettle();
        await shoot(tester, '$tag-9-settings');
        await scrollToEnd(tester);
        await shoot(tester, '$tag-10-settings-scrolled');
        expect(problems, isEmpty, reason: 'The screen jumped between verses');
      });
    }
  }

  for (final open in [false, true]) {
    final tag = 'full-bn-group${open ? '-sanskrit-open' : ''}';
    testWidgets(tag, (tester) async {
      await start(tester, {
        'first_launch': day1,
        'mode': 'full',
        'language': 'bn',
        'theme': 'dark',
        'reveal_all': true,
        'full_sanskrit': open,
      });
      await shoot(tester, '$tag-1-home');
      final read = find.byKey(const ValueKey('daily-passage'));
      await tapVisible(tester, read);
      await shoot(tester, '$tag-2-verse');
      await scrollToEnd(tester);
      await shoot(tester, '$tag-3-verse-scrolled');
    });
  }
}
