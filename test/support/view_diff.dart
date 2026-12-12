// Element-by-element diff of two screens (his rule, 12 Dec: Simple and Full differ only
// in WHICH features they show, never in size, place or legibility).
import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'view_facts.dart';

String _px(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);

bool _isHeader(Seen s) => s.rect.top < 80 && s.pinned;

/// Differences a person could see between [a] (named [an]) and [b] ([bn]).
///
/// Elements are matched by what they are (same text, same icon, same
/// button label, in order). Matched pairs must agree on font size, weight,
/// colour, width, left edge, height, the gap to the element above, being
/// pinned or scrolling, and their order. The header must sit at the same
/// height. Anything in only one view is listed too, so an allow-list can
/// say which features one view may have and the other not.
List<String> diffViews(String an, List<Seen> a, String bn, List<Seen> b) {
  final out = <String>[];
  // Inner text of buttons and boxes is compared on its own; the language
  // button's coloured letter tiles are one control, compared as a button.
  bool keep(Seen s) => !(s.kind == 'box' && s.inTap);
  final xs = a.where(keep).toList();
  final ys = b.where(keep).toList();

  String id(Seen s) => '${s.kind}:${s.key}';
  final used = <Seen>{};
  final pairs = <(Seen, Seen)>[];
  final matched = <Seen>{};

  // 1. Same thing, near the same place. The same text can appear twice
  //    (a heading and a bar label): take the nearest.
  void byKey(double maxDistance) {
    for (final x in xs) {
      if (matched.contains(x)) continue;
      Seen? y;
      var best = maxDistance;
      for (final c in ys) {
        if (used.contains(c) || id(c) != id(x)) continue;
        final d = (c.rect.center - x.rect.center).distance;
        if (d < best) {
          best = d;
          y = c;
        }
      }
      if (y != null) {
        used.add(y);
        matched.add(x);
        pairs.add((x, y));
      }
    }
  }

  byKey(150);

  // 2. Same place, same kind, different words (a heading that says "Verse"
  //    in one view and "Today's verse" in the other): one element whose
  //    wording differs, not two features.
  for (final x in xs) {
    if (matched.contains(x)) continue;
    if (x.kind != 'text' && x.kind != 'button') continue;
    if (x.inTap && x.kind == 'text') continue;
    final y = ys.cast<Seen?>().firstWhere(
      (y) =>
          !used.contains(y) &&
          y!.kind == x.kind &&
          !(y.inTap && y.kind == 'text') &&
          (x.kind == 'text' || (y.rect.height - x.rect.height).abs() <= 4) &&
          (y.rect.top - x.rect.top).abs() < 30 &&
          (y.rect.left - x.rect.left).abs() < 30 &&
          y.pinned == x.pinned,
      orElse: () => null,
    );
    if (y == null) continue;
    used.add(y);
    matched.add(x);
    out.add('wording: "${x.key}" in $an, "${y.key}" in $bn');
    pairs.add((x, y));
  }

  // 3. Same thing anywhere else on the screen.
  byKey(double.infinity);

  final onlyA = xs.where((x) => !matched.contains(x)).toList();
  final onlyB = ys.where((y) => !used.contains(y)).toList();

  // Parts of a feature (the days inside "This week") go with the feature.
  bool partOfOnly(Seen s, List<Seen> only) => only.any(
    (o) =>
        !identical(o, s) &&
        (o.kind == 'box' || o.kind == 'button') &&
        o.rect.inflate(0.5).contains(s.rect.topLeft) &&
        o.rect.inflate(0.5).contains(s.rect.bottomRight) &&
        o.rect.width * o.rect.height > s.rect.width * s.rect.height,
  );
  // Only what a person sees counts as missing from the other view: a
  // long page builds its lower part lazily, so something scrolled far out
  // of sight may simply not be built yet in the other view.
  onlyA.removeWhere((x) => !x.onScreen);
  onlyB.removeWhere((y) => !y.onScreen);
  for (final x in onlyA) {
    if (x.inTap && x.kind != 'button') continue; // reported with its button
    if (partOfOnly(x, onlyA)) continue;
    out.add('only in $an: $x');
  }
  for (final y in onlyB) {
    if (y.inTap && y.kind != 'button') continue;
    if (partOfOnly(y, onlyB)) continue;
    out.add('only in $bn: $y');
  }

  for (final (x, y) in pairs) {
    final what = '${x.kind} "${x.key}"';
    if (x.fontSize != null &&
        y.fontSize != null &&
        (x.fontSize! - y.fontSize!).abs() > 0.5) {
      out.add(
        'text size: $what ${_px(x.fontSize!)} px in $an, '
        '${_px(y.fontSize!)} px in $bn',
      );
    }
    if (x.weight != y.weight && x.kind == 'text') {
      out.add('weight: $what w${x.weight} in $an, w${y.weight} in $bn');
    }
    if (x.color != y.color && x.kind == 'text') {
      out.add(
        'colour: $what ${x.color?.toRadixString(16)} in $an, '
        '${y.color?.toRadixString(16)} in $bn',
      );
    }
    // Inside a button, the button's own place and size say it all.
    if (x.inTap || y.inTap) continue;
    if (x.pinned != y.pinned) {
      out.add(
        'placement: $what ${x.pinned ? 'pinned' : 'scrolls'} in $an, '
        '${y.pinned ? 'pinned' : 'scrolls'} in $bn',
      );
    }
    if (x.kind == 'box') {
      if (x.radius != y.radius) {
        out.add('corner: $what ${x.radius} in $an, ${y.radius} in $bn');
      }
      if (x.border != y.border) {
        out.add('edge: $what ${x.border} in $an, ${y.border} in $bn');
      }
    }
    final bothSeen = x.onScreen && y.onScreen;
    if ((x.rect.width - y.rect.width).abs() > 2 ||
        (x.rect.height - y.rect.height).abs() > 2) {
      // A paragraph of the same size and width wraps the same; a wording
      // difference is reported above, not as a size.
      if (x.key == y.key || x.kind != 'text') {
        out.add(
          'size: $what ${_px(x.rect.width)}x${_px(x.rect.height)} in $an, '
          '${_px(y.rect.width)}x${_px(y.rect.height)} in $bn',
        );
      }
    }
    if ((x.rect.left - y.rect.left).abs() > 2 && x.key == y.key) {
      out.add(
        'left edge: $what at ${_px(x.rect.left)} in $an, '
        '${_px(y.rect.left)} in $bn',
      );
    }
    if (bothSeen &&
        _isHeader(x) &&
        _isHeader(y) &&
        (x.rect.top - y.rect.top).abs() > 2) {
      out.add(
        'height on screen: $what top ${_px(x.rect.top)} in $an, '
        '${_px(y.rect.top)} in $bn',
      );
    }
  }

  // Order and spacing, among things both views show on screen.
  final seen = pairs.where((p) => p.$1.onScreen && p.$2.onScreen).toList();
  int cmp(Rect r, Rect s) {
    if (r.bottom <= s.top + 1) return -1;
    if (s.bottom <= r.top + 1) return 1;
    return 0;
  }

  final orderBad = <String>{};
  for (var i = 0; i < seen.length; i++) {
    for (var j = i + 1; j < seen.length; j++) {
      final ca = cmp(seen[i].$1.rect, seen[j].$1.rect);
      final cb = cmp(seen[i].$2.rect, seen[j].$2.rect);
      if (ca != 0 && cb != 0 && ca != cb) {
        final up = ca < 0 ? seen[i].$1 : seen[j].$1;
        final down = ca < 0 ? seen[j].$1 : seen[i].$1;
        orderBad.add(
          'order: "${up.key}" above "${down.key}" in $an, below it in $bn',
        );
      }
    }
  }
  out.addAll(orderBad);

  // Gap to the element above, within the same group (scroll or pinned).
  final byTop = [...seen]
    ..sort((p, q) => p.$1.rect.top.compareTo(q.$1.rect.top));
  for (var i = 1; i < byTop.length; i++) {
    final (x0, y0) = byTop[i - 1];
    final (x1, y1) = byTop[i];
    if (x0.pinned != x1.pinned || y0.pinned != y1.pinned) continue;
    if (x0.inTap || x1.inTap) continue;
    if (cmp(x0.rect, x1.rect) >= 0 || cmp(y0.rect, y1.rect) >= 0) continue;
    // Something only one view has (a feature) between them: no compare.
    bool between(List<Seen> all, Seen p, Seen q) => all.any(
      (o) =>
          !o.inTap &&
          o.onScreen &&
          o.kind != 'box' &&
          o.rect.top >= p.rect.bottom - 1 &&
          o.rect.bottom <= q.rect.top + 1 &&
          !identical(o, p) &&
          !identical(o, q),
    );
    if (between(xs, x0, x1) || between(ys, y0, y1)) continue;
    final ga = x1.rect.top - x0.rect.bottom;
    final gb = y1.rect.top - y0.rect.bottom;
    if ((ga - gb).abs() > 3 && x1.key == y1.key && x0.key == y0.key) {
      out.add(
        'gap: "${x0.key}" to "${x1.key}" ${_px(ga)} in $an, '
        '${_px(gb)} in $bn',
      );
    }
  }
  return out.map((s) => s.substring(0, math.min(s.length, 220))).toList();
}

/// A difference a person reviewed and allowed, with the reason.
class Allowed {
  const Allowed(this.pattern, this.why, {this.on});
  final String pattern;
  final String why;

  /// Only on this screen pair (null: on every pair).
  final String? on;
  bool covers(String finding, String pair) =>
      (on == null || on == pair) && RegExp(pattern).hasMatch(finding);
}

/// Findings not covered by [allowed] on screen pair [pair].
List<String> notAllowed(
  List<String> findings,
  List<Allowed> allowed, [
  String pair = '',
]) => [
  for (final f in findings)
    if (!allowed.any((a) => a.covers(f, pair))) f,
];
