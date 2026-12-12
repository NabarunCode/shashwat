// Does every control earn its place? (12 Dec 2026)
//
// Nabarun found, by eye: a "Read the verse" button that opened the verse
// already on screen; a "Today" tag on the picture; an orange "Verse of the
// day" pill that looked like a button and did nothing. No test asked these
// questions. These checks do, on every screen:
//   1. a button must not open a page that only repeats what is on screen;
//   2. something that looks like a button (a pill, teal text) must react to
//      a tap, and something that reacts must look like it can;
//   3. no tag or label sitting on the picture, and no label that only says
//      again what another label on the same screen already says.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'view_facts.dart';

/// Teal means "tap me" (D23), in light and dark.
const tealColours = {0xFF0B6E72, 0xFF63C6CB};

/// Long texts: what a page is about (meanings, notes), not its chrome.
Set<String> mainTexts(List<Seen> s) => {
  for (final e in s)
    if (e.kind == 'text' && !e.inTap && e.key.length >= 25 && e.onScreen) e.key,
};

/// The page on top (a pushed page, a sheet or a dialog).
Object? topRoute(WidgetTester t) {
  Object? found;
  void v(Element e) {
    final w = e.widget;
    if (w.runtimeType.toString().startsWith('_ModalScopeStatus')) {
      final r = (w as dynamic).route as Route<dynamic>;
      if (r.isCurrent) found = r;
    }
    e.visitChildren(v);
  }

  v(t.binding.rootElement!);
  return found;
}

/// Static checks 2 and 3 on what is on screen now.
List<String> labelFindings(List<Seen> s) {
  final out = <String>[];
  for (final e in s.where((e) => e.onScreen)) {
    // 2a. A pill or chip with words that does nothing on a tap.
    if (e.kind == 'box' &&
        !e.inTap &&
        e.label.isNotEmpty &&
        !e.label.startsWith('[icon') &&
        e.label.length <= 40 &&
        e.rect.height <= 70 &&
        e.rect.height >= 20 &&
        e.rect.width < 300 &&
        (e.border != null || e.fill != null)) {
      final hasTap = s.any(
        (b) => b.tappable && b.rect.overlaps(e.rect.deflate(2)),
      );
      if (!hasTap) out.add('looks like a button, does nothing: $e');
    }
    // 2b. Teal text that is not tappable.
    if (e.kind == 'text' &&
        !e.inTap &&
        e.color != null &&
        tealColours.contains(e.color) &&
        !s.any((b) => b.tappable && b.rect.contains(e.rect.center))) {
      out.add('teal like a link, does nothing: $e');
    }
    // 3a. A tag on the picture.
    if ((e.kind == 'text' || e.kind == 'box') && e.overImage && !e.inTap) {
      out.add('tag on the picture: $e');
    }
  }
  // 3b. The same short label twice on one screen (not inside buttons:
  // a bar label and a heading with the same words say it twice).
  final short = <String, List<Seen>>{};
  for (final e in s.where((e) => e.onScreen && e.kind == 'text' && !e.inTap)) {
    final k = e.key.trim();
    if (k.length < 4 || k.length > 30 || RegExp(r'^[\d.,:\s·]+$').hasMatch(k)) {
      continue;
    }
    short.putIfAbsent(k, () => []).add(e);
  }
  for (final e in short.entries) {
    if (e.value.length > 1) {
      out.add('same label twice: "${e.key}" (${e.value.length} times)');
    }
  }
  // 2c. Tappable, but nothing says so: no box, no teal, no icon, no
  // underline. (Rows in a list with a chevron count as tappable-looking.)
  for (final b in s.where((b) => b.tappable && b.onScreen && !b.framed)) {
    final inside = s.where(
      (e) => !identical(e, b) && b.rect.inflate(1).contains(e.rect.center),
    );
    final looks = inside.any(
      (e) =>
          e.kind == 'icon' ||
          e.kind == 'box' ||
          e.kind == 'image' ||
          (e.kind == 'text' && tealColours.contains(e.color)),
    );
    // A segment of an outlined group (the translation switch).
    final inGroup = s.any(
      (e) =>
          e.kind == 'box' &&
          (e.border != null || e.fill != null) &&
          e.rect.inflate(1).contains(b.rect.topLeft) &&
          e.rect.inflate(1).contains(b.rect.bottomRight) &&
          e.rect.height <= b.rect.height + 16,
    );
    if (!looks &&
        !inGroup &&
        b.rect.height < 80 &&
        !b.key.contains('[icon') &&
        b.label.isNotEmpty) {
      out.add('reacts to a tap but looks like plain text: $b');
    }
  }
  return out;
}

/// Settles the screen; false if something keeps working past 5 s (fake
/// time), such as a share picture waiting on the phone.
Future<bool> settles(WidgetTester t) async {
  try {
    await t.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
    return true;
  } on FlutterError {
    return false;
  }
}

/// What a tap led to: the page on top and the main texts on it.
String outcome(WidgetTester t) {
  final r = topRoute(t);
  var depth = 0;
  void v(Element e) {
    if (e.widget.runtimeType.toString().startsWith('_ModalScopeStatus')) {
      depth++;
    }
    e.visitChildren(v);
  }

  v(t.binding.rootElement!);
  final texts = [
    for (final e in seeOnScreen(t))
      // On the page, seen or scrolled away: where the page is scrolled to
      // is not where the button led.
      if (e.kind == 'text' && !e.inTap && e.key.length >= 25)
        '${e.key}@${e.fontSize?.round()}',
  ]..sort();
  return '${r.runtimeType}/$depth|${texts.join('|')}';
}

/// Check 1b: two different buttons that lead to the same place (after one
/// Next, a "Today" button did what Previous does). [outcomes] maps each
/// button label to [outcome] after tapping it; [start] is the outcome of
/// doing nothing.
List<String> sameAs(
  Map<String, String> outcomes,
  String start, [
  bool Function(String a, String b)? allowed,
]) {
  final out = <String>[];
  final labels = outcomes.keys.toList();
  for (var i = 0; i < labels.length; i++) {
    for (var j = i + 1; j < labels.length; j++) {
      final a = outcomes[labels[i]]!, b = outcomes[labels[j]]!;
      if (a == b &&
          a != start &&
          !(allowed?.call(labels[i], labels[j]) ?? false)) {
        out.add('"${labels[j]}" does the same as "${labels[i]}"');
      }
    }
  }
  return out;
}

/// Check 1: tap [button] (found again after [open]) and say whether the
/// page it opens only repeats what was on screen before.
Future<String?> repeatsShown(
  WidgetTester t,
  Future<void> Function() open,
  Seen button,
) async {
  await open();
  var target = seeOnScreen(
    t,
  ).firstWhere((b) => b.tappable && b.key == button.key, orElse: () => button);
  if (!target.onScreen && target.element != null) {
    // Scrolled out of sight: bring it in, as a reader would.
    final el = target.element!;
    final f = find.byElementPredicate(
      (e) => identical(e, el),
      skipOffstage: false,
    );
    if (f.evaluate().isEmpty) return null; // gone after a fresh start
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    target = seeOnScreen(t).firstWhere(
      (b) => b.tappable && b.key == button.key,
      orElse: () => target,
    );
  }
  final before = seeOnScreen(t);
  final shownBefore = mainTexts(before);
  final routeBefore = topRoute(t);
  await t.tapAt(target.rect.center);
  if (!await settles(t)) {
    // Still busy (a share picture being drawn, a sheet from the phone):
    // it acted in place; nothing new opened in the app.
    return null;
  }
  final routeAfter = topRoute(t);
  if (identical(routeAfter, routeBefore)) return null; // acted in place
  final seenAfter = seeOnScreen(t);
  final after = mainTexts(seenAfter);
  if (after.isEmpty) return null; // a menu or a sheet
  final repeated = after.where(shownBefore.contains).length;
  if (repeated / after.length >= 0.7) {
    return '"${button.label}" opens a page that repeats what was on screen '
        '($repeated of ${after.length} main texts were already shown)';
  }
  // The new page's main text (its biggest long text) was already on screen
  // at nearly full size: the button opens what the reader is looking at.
  // (A one-line preview in small type, like "Continue where you left off",
  // is not a repeat.)
  final longs =
      seenAfter
          .where(
            (e) =>
                e.kind == 'text' &&
                !e.inTap &&
                e.onScreen &&
                e.key.length >= 25 &&
                e.fontSize != null,
          )
          .toList()
        ..sort((a, b) => b.fontSize!.compareTo(a.fontSize!));
  if (longs.isNotEmpty) {
    final main = longs.first;
    final was = before.where(
      (e) =>
          e.kind == 'text' &&
          e.onScreen &&
          e.key == main.key &&
          e.fontSize != null &&
          e.fontSize! >= main.fontSize! * 0.75,
    );
    if (was.isNotEmpty) {
      return '"${button.label}" opens a page whose main text was already on '
          'screen ("${main.key}")';
    }
  }
  return null;
}
