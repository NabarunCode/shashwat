// Design lock (D27): the sizes, colours and rules Nabarun has approved, written
// down as numbers so a change elsewhere can never shrink or move them by
// accident. Every value below quotes the decision it comes from in
// docs/DECISIONS.md. The numbers are typed here on purpose, not read from
// lib/: if the app code changes a locked value, this test fails.
//
// All sizes are logical pixels (dp), which Android scales to every screen's
// density: 56 dp is about 9 mm on a small phone, a large phone and a tablet
// alike, and the phone's own font size setting scales text on top. Sizes are
// minimums: bigger is fine (e.g. on a tablet), smaller fails.
//
// To change a locked value: get Nabarun's approval first, record it in
// docs/DECISIONS.md, then change the number here in the same pull request.
//
// Run with: flutter test test/design_lock_test.dart
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/theme.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/widgets/language_picker.dart';
import 'package:shashwat/widgets/listen_button.dart';
import 'package:shashwat/widgets/picture_card.dart';
import 'package:shashwat/widgets/screen_shape.dart';
import 'package:shashwat/widgets/reading_controls.dart';
import 'package:shashwat/widgets/sanskrit_text.dart';

import 'support/ui_harness.dart';

// ---------------------------------------------------------------------------
// Locked values
// ---------------------------------------------------------------------------

/// D25 (9 Dec 2026): Language, Text size and Settings are 56 px circles in
/// both views. In PR 17 a change made Simple's buttons 48 px by accident.
const headerButtonPx = 56.0;

/// D23: every tap target at least 48 x 48 px (Android guideline).
const minTapTargetPx = 48.0;

/// D23: supporting text at least 14 px (at phone font 1.0, app text 1x).
const minTextPx = 14.0;

/// Simple mode (CLAUDE.md, D21): reading text 19 to 24 px at 1x; body 20 px.
const simpleReadingMinPx = 19.0;
const simpleReadingMaxPx = 24.0;
const simpleBodyPx = 20.0;

/// D21: one text size for both views, four steps.
const textSteps = [1.0, 1.25, 1.5, 1.75];

/// D23: Simple's Next button is the one filled saffron button, 56 px high.
/// D55 (12 Dec 2026): Full's Verse of the day card has no "Read the verse"
/// button (the verse is already on screen); Listen is its one action, at
/// least 48 px high. It was a filled saffron 48 px button under D23.
const simpleMainButtonPx = 56.0;
const fullMainButtonPx = 48.0;

/// D23: light theme colours (AA 4.5:1 on the light background).
const lightTeal = Color(0xFF0B6E72);
const lightSaffron = Color(0xFF9A5000);
const lightMuted = Color(0xFF4A6564);

/// D23: body text contrast at least 4.5:1 (WCAG AA).
const minContrast = 4.5;

/// D26 (9 Dec 2026): pictures are always 2:1 (width twice the height), at
/// most 280 px high (tablets) and at most 20% of the screen height (short
/// phones), in Simple, Full and the verse screen. This replaced the fixed
/// heights of D18, D21 and D23 (110, 72, 90 and 150 px).
const pictureAspect = 2.0;
const pictureMaxPx = 280.0;
const pictureMaxScreenFraction = 0.2;

/// D29 (9 Dec 2026): on short screens (under 720 dp high) bigger text makes
/// the picture smaller (20% divided by the text size), so the meaning starts
/// above the fold. In dark mode the picture is dimmed by 15%.
const pictureShortScreenPx = 720.0;
const pictureDarkDim = 0.15;

/// D27: on tablets and sideways phones the app is at most 600 dp wide,
/// centred, so lines stay readable. No phone is that wide.
const maxReadingWidthPx = 600.0;

/// D23: bottom bar is Verse of the day (D48), Read, Feelings.
const bottomBarItems = 3;

// ---------------------------------------------------------------------------
// Known breaks of the rules above, found when this guard was added (9 Dec
// 2026). They were already in the app before the guard. The list may only
// shrink: a new break fails the test, and so does a fixed one that is still
// listed (remove it, so it can't come back). Fixing them changes how the app
// looks, so that waits for Nabarun's go-ahead.
// ---------------------------------------------------------------------------
const knownBreaks = <String>{
  // D52 (11 Dec 2026): Full view's own bar, the same one as on its home
  // tabs (13 px labels, listed below for them), now also on the verse
  // screen at Nabarun's choice. Not a new size: the same approved bar.
  'verse: text 13 px "Feelings"',
  'verse: text 13 px "Read"',
  'verse: text 13 px "Daily verse"',
  'feelings: text 13 px "Feelings"',
  'feelings: text 13 px "Read"',
  'feelings: text 13 px "Daily verse"',
  'full: text 13 px "1×"',
  'full: text 13 px "Feelings"',
  'full: text 13 px "Read"',
  'full: text 13 px "Daily verse"',
  'read: text 13 px "Feelings"',
  'read: text 13 px "Read"',
  'read: text 13 px "Daily verse"',
  // Fixed 19 Dec (D80): the translation switch is 48 dp with 15 px labels.
  'simple: text 13 px "1×"',
  'verse: text 13 px "1×"',
};

// ---------------------------------------------------------------------------

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Text drawn smaller than [minTextPx], skipping pure decoration (the
/// language mark tiles are hidden from screen readers and are a logo).
List<String> _smallText(WidgetTester t, String screen) {
  final out = <String>[];
  void walk(RenderObject r) {
    if (r is RenderParagraph) {
      double? size;
      r.text.visitChildren((s) {
        if (s is TextSpan && s.style?.fontSize != null) {
          size ??= s.style!.fontSize;
        }
        return true;
      });
      final px = r.textScaler.scale(size ?? 14);
      final text = r.text.toPlainText().replaceAll('\n', ' ').trim();
      final decorative = text.length == 1 && 'Aअঅ'.contains(text);
      if (px < minTextPx - 0.01 &&
          !decorative &&
          text.isNotEmpty &&
          _onScreen(t, r)) {
        final short = text.length > 24 ? text.substring(0, 24) : text;
        out.add('$screen: text ${px.toStringAsFixed(0)} px "$short"');
      }
    }
    _visitShown(r, walk);
  }

  walk(t.binding.renderViews.first);
  return out;
}

/// Visits only children that are on show: the current tab of an
/// IndexedStack, onstage routes, nothing Offstage.
void _visitShown(RenderObject r, void Function(RenderObject) visit) {
  if (r is RenderOffstage && r.offstage) return;
  if (r is RenderIndexedStack) {
    var i = 0;
    r.visitChildren((c) {
      if (i++ == (r.index ?? 0)) visit(c);
    });
    return;
  }
  if (r.runtimeType.toString() == '_RenderTheater') {
    r.visitChildrenForSemantics(visit);
    return;
  }
  r.visitChildren(visit);
}

/// True when [r] is at least partly inside the phone screen.
bool _onScreen(WidgetTester t, RenderBox r) {
  if (!r.hasSize || !r.attached) return false;
  final view = t.view.physicalSize / t.view.devicePixelRatio;
  final rect = MatrixUtils.transformRect(
    r.getTransformTo(null),
    Offset.zero & r.size,
  );
  if (!rect.overlaps(Offset.zero & view)) return false;
  // Laid out ahead inside a scroll view but clipped by it is not on show
  // (Full's pinned controls, D55, put the scroll's edge above the screen's).
  for (RenderObject? p = r.parent; p != null; p = p.parent) {
    if (p is RenderViewportBase && p.hasSize) {
      final clip = MatrixUtils.transformRect(
        p.getTransformTo(null),
        Offset.zero & p.size,
      );
      if (!rect.overlaps(clip)) return false;
    }
  }
  return true;
}

/// Tap targets smaller than 48 x 48 px, from the semantics tree (the same
/// check as Android's accessibility scanner).
List<String> _smallTargets(WidgetTester t, String screen) {
  final out = <String>[];
  final view = t.view.physicalSize / t.view.devicePixelRatio;
  void walk(SemanticsNode n, Matrix4 transform) {
    final m = transform.clone();
    if (n.transform != null) m.multiply(n.transform!);
    final data = n.getSemanticsData();
    final rect = MatrixUtils.transformRect(m, n.rect);
    final tappable =
        data.hasAction(SemanticsAction.tap) ||
        data.hasAction(SemanticsAction.longPress);
    final onScreen =
        rect.left >= -1 &&
        rect.top >= -1 &&
        rect.right <= view.width + 1 &&
        rect.bottom <= view.height + 1;
    // A list row cut off by its list's edge (half scrolled under the bottom
    // bar) is not judged either: the row itself is full size.
    final clip = n.parentPaintClipRect;
    final clippedByList =
        clip != null &&
        (n.rect.top <= clip.top + 0.5 || n.rect.bottom >= clip.bottom - 0.5) &&
        n.rect.height < minTapTargetPx - 0.5 &&
        n.rect.width >= minTapTargetPx;
    if (tappable && onScreen && !n.isMergedIntoParent && !clippedByList) {
      // Like Android, a target clipped by the screen edge is not judged.
      if (rect.width < minTapTargetPx - 0.5 ||
          rect.height < minTapTargetPx - 0.5) {
        final name = [
          data.label,
          data.tooltip,
        ].firstWhere((s) => s.isNotEmpty, orElse: () => '?');
        final short = name.length > 24 ? name.substring(0, 24) : name;
        out.add(
          '$screen: target ${rect.width.round()}x${rect.height.round()} '
          '"${short.replaceAll('\n', ' ')}"',
        );
      }
    }
    n.visitChildren((c) {
      walk(c, m);
      return true;
    });
  }

  SemanticsNode? root = t.getSemantics(find.byType(MaterialApp).first);
  while (root!.parent != null) {
    root = root.parent;
  }
  walk(root, Matrix4.identity());
  return out;
}

void _expectHeaderButtons(WidgetTester t, String where) {
  Size? first;
  for (final type in [LanguageButton, TextSizeButton, SettingsButton]) {
    final f = find.byType(type);
    expect(f, findsOneWidget, reason: '$where: $type is missing');
    final size = t.getSize(f);
    expect(
      size.width,
      greaterThanOrEqualTo(headerButtonPx),
      reason: '$where: $type must be at least ${headerButtonPx}dp (D25)',
    );
    expect(size.height, size.width, reason: '$where: $type must be round');
    // D21: the three share one shape and size.
    expect(size, first ??= size, reason: '$where: header buttons differ');
    final material = t.widget<Material>(
      find.descendant(of: f, matching: find.byType(Material)).first,
    );
    expect(
      material.shape,
      isA<CircleBorder>(),
      reason: '$where: $type must be round (D25)',
    );
  }
}

void main() {
  setUpAll(loadAppFonts);

  group('Header buttons are 56 px circles (D25)', () {
    for (final mode in ['simple', 'full']) {
      for (final lang in ['en', 'hi', 'bn']) {
        for (final phone in [Phone.small, Phone.normal, ...Phone.others]) {
          for (final step in [0, 3]) {
            final where = '$mode $lang ${phone.name} step $step';
            testWidgets(where, (t) async {
              await startApp(
                t,
                phone,
                readerPrefs(mode: mode, lang: lang, dark: true, textStep: step),
              );
              _expectHeaderButtons(t, where);
            });
          }
        }
      }
    }
    testWidgets('verse screen text size button', (t) async {
      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'full', lang: 'en', dark: true),
      );
      await t.tap(find.byKey(const ValueKey('daily-passage')));
      await t.pumpAndSettle();
      final f = find.byType(TextSizeButton);
      expect(t.getSize(f).width, greaterThanOrEqualTo(headerButtonPx));
    });
  });

  // Tablets use the whole screen (D109); a 7 inch tablet held upright and a
  // phone held sideways keep one column of phone-like lines (D27).
  group('Screen shapes (D27, D109)', () {
    test('which window gets which layout', () {
      ScreenShape shape(double w, double h) =>
          ScreenShape.forWindow(Size(w, h));
      expect(shape(360, 640), ScreenShape.phone);
      expect(shape(448, 998), ScreenShape.phone);
      expect(shape(600, 960), ScreenShape.phone, reason: '7 inch upright');
      expect(shape(998, 448), ScreenShape.phone, reason: 'phone sideways');
      expect(shape(800, 1280), ScreenShape.upright);
      expect(shape(1280, 800), ScreenShape.sideways);
      expect(shape(960, 600), ScreenShape.sideways, reason: '7 in. sideways');
      expect(shape(640, 800), ScreenShape.upright, reason: 'split screen');
      expect(shape(400, 800), ScreenShape.phone, reason: 'split screen');
    });
    for (final (phone, width) in [
      (Phone.tablet7, maxReadingWidthPx),
      (const Phone('phone sideways', Size(998, 448), 1), maxReadingWidthPx),
      (Phone.tablet10, 800.0),
    ]) {
      for (final mode in ['simple', 'full']) {
        testWidgets('$mode ${phone.name}', (t) async {
          await startApp(
            t,
            phone,
            readerPrefs(mode: mode, lang: 'en', dark: true),
          );
          final rect = t.getRect(find.byType(Scaffold).first);
          expect(rect.width, width);
          expect(
            rect.center.dx,
            closeTo(phone.size.width / 2, 1),
            reason: 'centred',
          );
        });
      }
    }
  });

  test('Text size steps and Simple body size (D21)', () {
    expect(AppState.textScales, textSteps);
  });

  test('Light colours and contrast (D23)', () {
    Palette.isDark = false;
    expect(Palette.teal, lightTeal);
    expect(Palette.saffron, lightSaffron);
    expect(Palette.muted, lightMuted);
    for (final dark in [true, false]) {
      Palette.isDark = dark;
      final theme = dark ? 'dark' : 'light';
      for (final bg in {
        'ground': Palette.ground,
        'surface': Palette.surface,
      }.entries) {
        for (final fg in {
          'text': Palette.text,
          'muted': Palette.muted,
          'teal': Palette.teal,
          'saffron': Palette.saffron,
        }.entries) {
          expect(
            _contrast(fg.value, bg.value),
            greaterThanOrEqualTo(minContrast),
            reason: '$theme ${fg.key} on ${bg.key}',
          );
        }
      }
      // Words on the filled saffron button.
      expect(
        _contrast(Palette.ground, Palette.saffron),
        greaterThanOrEqualTo(minContrast),
        reason: '$theme button text on saffron',
      );
    }
    Palette.isDark = true;
  });

  group('Simple view (CLAUDE.md, D18, D21, D23)', () {
    for (final lang in ['en', 'hi', 'bn']) {
      testWidgets('reading text, Next, picture, Sanskrit $lang', (t) async {
        final state = await startApp(
          t,
          Phone.normal,
          readerPrefs(mode: 'simple', lang: lang, dark: true),
        );
        expect(state.simpleTextSize, simpleBodyPx);

        // Reading text (any paragraph of 60+ letters) is 19 to 24 px.
        var reading = 0;
        void walk(RenderObject r) {
          if (r is RenderParagraph && r.text.toPlainText().length >= 60) {
            double? size;
            r.text.visitChildren((s) {
              if (s is TextSpan && s.style?.fontSize != null) {
                size ??= s.style!.fontSize;
              }
              return true;
            });
            final px = r.textScaler.scale(size ?? 14);
            reading++;
            expect(
              px,
              inInclusiveRange(simpleReadingMinPx, simpleReadingMaxPx),
              reason: 'Simple reading text is ${px}px',
            );
          }
          r.visitChildren(walk);
        }

        walk(t.binding.renderViews.first);
        expect(reading, greaterThan(0), reason: 'no reading text found');

        // Next: the one filled saffron button, 56 px high.
        final buttons = t.widgetList<OutlinedButton>(
          find.byType(OutlinedButton),
        );
        final filled = buttons.where(
          (b) => b.style?.backgroundColor?.resolve({}) == Palette.saffron,
        );
        expect(filled.length, 1, reason: 'one main (saffron) button');
        expect(
          t.getSize(find.byWidget(filled.single)).height,
          greaterThanOrEqualTo(simpleMainButtonPx),
        );

        // Sanskrit is never hidden (pictures: see the D26 group below).
        expect(find.byType(SanskritBlock), findsWidgets);
      });
    }
  });

  group('Pictures 2:1 on every screen size (D26)', () {
    void checkPicture(WidgetTester t, String where, {double textScale = 1}) {
      final screen = t.view.physicalSize / t.view.devicePixelRatio;
      final screenH = screen.height, screenW = screen.width;
      final size = t.getSize(find.byType(PictureCard).first);
      final fraction = screenH < pictureShortScreenPx && textScale > 1
          ? pictureMaxScreenFraction / textScale
          : pictureMaxScreenFraction;
      // An upright tablet's picture runs across the full width (D109).
      final want = size.width > maxReadingWidthPx
          ? math.min(screenW / pictureAspect, screenH * 0.32)
          : math.min(
              size.width / pictureAspect,
              math.min(pictureMaxPx, screenH * fraction),
            );
      expect(
        size.height,
        closeTo(want, 1),
        reason:
            '$where: picture ${size.width}x${size.height}, want 2:1 '
            'capped at $pictureMaxPx px and 20% of $screenH px',
      );
    }

    // Below D68's fold (app x system text under 1.6): tiny phone, 1.5x.
    testWidgets('short screen, 1.5x text: smaller picture (D29)', (t) async {
      await startApp(
        t,
        Phone.tiny,
        readerPrefs(mode: 'simple', lang: 'bn', dark: true, textStep: 2),
      );
      checkPicture(t, 'simple tiny 1.5x', textScale: 1.5);
      expect(
        find.byKey(const ValueKey('picture-dark-dim')),
        findsWidgets,
        reason: 'dark mode dims the picture (D29)',
      );
    });

    // D68: big text (app x system >= 1.6) on a short phone folds the slot
    // away; the picture still runs behind the header and heading.
    testWidgets('short screen, 1.75x text: slot folds away (D68)', (t) async {
      await startApp(
        t,
        Phone.small,
        readerPrefs(mode: 'simple', lang: 'bn', dark: true, textStep: 3),
      );
      expect(t.getSize(find.byType(PictureCard).first).height, 0);
    });

    test('locked numbers match the app (D26, D29)', () {
      expect(PictureCard.shortScreen, pictureShortScreenPx);
      expect(PictureCard.darkDim, pictureDarkDim);
      expect(PictureCard.maxScreenFraction, pictureMaxScreenFraction);
    });

    for (final phone in [Phone.small, Phone.normal, ...Phone.others]) {
      testWidgets('Simple ${phone.name}', (t) async {
        await startApp(
          t,
          phone,
          readerPrefs(mode: 'simple', lang: 'en', dark: true),
        );
        checkPicture(t, 'simple ${phone.name}');
      });
      testWidgets('Full and verse ${phone.name}', (t) async {
        await startApp(
          t,
          phone,
          readerPrefs(mode: 'full', lang: 'en', dark: false),
        );
        checkPicture(t, 'full ${phone.name}');
        await t.ensureVisible(find.byKey(const ValueKey('daily-passage')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('daily-passage')));
        await t.pumpAndSettle();
        checkPicture(t, 'verse ${phone.name}');
      });
    }
  });

  group('Full view (D18, D23)', () {
    for (final lang in ['en', 'hi', 'bn']) {
      testWidgets('main button, bottom bar, pictures $lang', (t) async {
        await startApp(
          t,
          Phone.normal,
          readerPrefs(mode: 'full', lang: lang, dark: false),
        );
        expect(
          find.byType(NavigationDestination),
          findsNWidgets(bottomBarItems),
        );
        final card = find.byType(TodayVerseCard);
        expect(
          find.descendant(of: card, matching: find.byType(FilledButton)),
          findsNothing,
          reason: 'no Read the verse button on the card (D55)',
        );
        // Previous, Next and Listen pinned under the scroll, the same
        // order and sizes as Simple view (D55).
        final controls = find.byType(DailyControls);
        final listen = find.descendant(
          of: controls,
          matching: find.byType(ListenButton),
        );
        expect(
          t.getSize(listen).height,
          greaterThanOrEqualTo(fullMainButtonPx),
        );
        final next = find.byKey(const ValueKey('daily-next'));
        expect(
          t.getSize(next).height,
          greaterThanOrEqualTo(simpleMainButtonPx),
        );
        expect(t.widget<BigButton>(next).primary, isTrue);
        expect(find.byType(SanskritBlock), findsWidgets);
        final read = find.byKey(const ValueKey('daily-passage'));
        await t.ensureVisible(read);
        await t.pumpAndSettle();

        await t.tap(read);
        await t.pumpAndSettle();
        // On the verse screen it may sit below the fold of its lazy list
        // (the view link under Listen, D71): scroll to it, never hidden.
        await t.dragUntilVisible(
          find.byType(SanskritBlock),
          find.byType(ListView).last,
          const Offset(0, -150),
        );
        expect(find.byType(SanskritBlock), findsWidgets);
      });
    }
  });

  testWidgets('Tap targets 48 px and text 14 px on every screen (D23)', (
    t,
  ) async {
    final found = <String>[];
    Future<void> check(String screen) async {
      await t.pumpAndSettle();
      found
        ..addAll(_smallTargets(t, screen))
        ..addAll(_smallText(t, screen));
    }

    final semantics = t.ensureSemantics();
    for (final phone in [Phone.normal]) {
      // Welcome (first launch).
      await startApp(t, phone, {'theme': 'light'});
      await check('welcome');

      await startApp(
        t,
        phone,
        readerPrefs(mode: 'simple', lang: 'en', dark: false),
      );
      await check('simple');
      await t.tap(find.byType(SettingsButton));
      await check('settings');

      await startApp(
        t,
        phone,
        readerPrefs(mode: 'full', lang: 'en', dark: false),
      );
      await check('full');
      await t.tap(find.byType(NavigationDestination).at(1));
      await check('read');
      await t.tap(find.byType(NavigationDestination).at(2));
      await check('feelings');
      await t.tap(find.byType(NavigationDestination).at(0));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('daily-passage')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('daily-passage')));
      await check('verse');
    }
    semantics.dispose();

    final unique = found.toSet();
    final added = unique.difference(knownBreaks).toList()..sort();
    final fixed = knownBreaks.difference(unique).toList()..sort();
    expect(
      added,
      isEmpty,
      reason:
          'New breaks of the D23 sizes. Make them at least '
          '${minTapTargetPx}px / ${minTextPx}px:\n${added.join('\n')}',
    );
    expect(
      fixed,
      isEmpty,
      reason:
          'Fixed, so remove from knownBreaks (it must not come back):\n'
          '${fixed.join('\n')}',
    );
  });
}
