// What a person sees on screen, as data (view diff, 12 Dec 2026).
//
// Nabarun kept finding Simple / Full differences by eye that no test saw:
// a 24 vs 28 px title, a box round the verse only in Full, 16 vs 22 px
// text, Listen above Previous / Next in one view and below in the other,
// tags on the picture. Each old test checked only the one thing he had
// already found. This reads EVERY visible element off the screen (text,
// icon, picture, button, box) with its size, place, font and colour, so
// two screens can be compared element by element, and a screen can be
// checked for buttons and labels that do not earn their place.
//
// Kept free of app imports on purpose: the same file runs on old commits
// to prove it would have caught his past finds (tools/replay_finds.sh).
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// One thing on screen.
class Seen {
  Seen({
    required this.kind,
    required this.key,
    required this.rect,
    this.fontSize,
    this.weight,
    this.color,
    this.radius,
    this.border,
    this.fill,
    this.tappable = false,
    this.inTap = false,
    this.overImage = false,
    this.label = '',
    this.pinned = false,
    this.onScreen = true,
    this.framed = false,
    this.element,
  });

  /// Where it lives in the widget tree (to scroll to it or tap it).
  final Element? element;

  /// A tappable thing that is drawn as a control (outlined or filled
  /// button, chip, switch, icon button, bar item).
  final bool framed;

  /// Inside the visible part of its scroll view (false: built but scrolled
  /// out of sight, or under the pinned controls).
  final bool onScreen;

  /// Outside every vertical scroll (stays put while the page scrolls).
  final bool pinned;

  /// text, icon, image, button or box.
  final String kind;

  /// What it is, the same in both views when it is the same thing: the
  /// text itself, the icon, the button's label, the box's first text.
  final String key;
  final Rect rect;
  final double? fontSize;
  final int? weight;
  final int? color;
  final double? radius;
  final String? border;
  final int? fill;
  final bool tappable;

  /// Inside something that reacts to a tap.
  final bool inTap;

  /// Sits on top of a picture.
  final bool overImage;

  /// Text inside (boxes and buttons).
  final String label;

  @override
  String toString() {
    final r =
        '${rect.left.round()},${rect.top.round()} '
        '${rect.width.round()}x${rect.height.round()}';
    final f = fontSize == null
        ? ''
        : ' ${fontSize!.toStringAsFixed(1)}px w$weight';
    return '$kind "$key" @$r$f';
  }
}

String _hex(Color c) => c.toARGB32().toRadixString(16).padLeft(8, '0');

String _clip(String s, [int n = 48]) {
  final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.length <= n ? t : t.substring(0, n);
}

bool isTappable(Widget w) {
  if (w is ButtonStyleButton) return w.onPressed != null;
  if (w is IconButton) return w.onPressed != null;
  if (w is InkWell) return w.onTap != null;
  if (w is ListTile) return w.onTap != null;
  if (w is NavigationDestination) return true;
  if (w is ChoiceChip) return w.onSelected != null;
  if (w is FilterChip) return w.onSelected != null;
  if (w is Switch) return w.onChanged != null;
  if (w is GestureDetector) return w.onTap != null;
  return false;
}

/// An InkWell drawn on a Material with its own shape (a round header
/// button, a card): it looks like a control.
bool _onShapedMaterial(Element e) {
  if (e.widget is! InkWell) return false;
  var hops = 0;
  Material? m;
  e.visitAncestorElements((a) {
    if (a.widget is Material) {
      m = a.widget as Material;
      return false;
    }
    return ++hops < 12;
  });
  final mat = m;
  if (mat == null) return false;
  final shape = mat.shape;
  final edged =
      shape is OutlinedBorder &&
      shape.side.style != BorderStyle.none &&
      shape.side.width > 0;
  final filled =
      mat.color != null &&
      mat.type != MaterialType.transparency &&
      shape != null;
  return edged || filled;
}

/// A row that holds a switch or a checkbox looks tappable.
bool _holdsToggle(Element e) {
  var found = false;
  void v(Element c) {
    if (found) return;
    final w = c.widget;
    if (w is Switch || w is Checkbox || w is Radio<Object?>) {
      found = true;
      return;
    }
    c.visitChildren(v);
  }

  e.visitChildren(v);
  return found;
}

/// Plain text inside [e], in reading order.
String textInside(Element e) {
  final b = <String>[];
  void v(Element c) {
    final r = c.renderObject;
    if (c.widget is RichText && r is RenderParagraph) {
      b.add(r.text.toPlainText());
    } else if (c.widget is Icon) {
      final i = (c.widget as Icon).icon;
      if (i != null) b.add('[icon ${i.codePoint.toRadixString(16)}]');
      return; // its glyph is not text
    }
    c.visitChildren(v);
  }

  v(e);
  return _clip(b.join(' '), 60);
}

TextStyle? _firstStyle(InlineSpan s) {
  TextStyle? found;
  s.visitChildren((c) {
    if (c is TextSpan && (c.text?.trim().isNotEmpty ?? false)) {
      found = c.style;
      return false;
    }
    return true;
  });
  return found ?? s.style;
}

/// Everything visible on the current page (the top route only, on screen
/// only: pages of a pager that are off to the side are not seen).
List<Seen> seeOnScreen(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  final screen = Offset.zero & size;
  final out = <Seen>[];

  Rect? rectOf(Element e) {
    final r = e.renderObject;
    if (r is RenderBox && r.hasSize && r.attached) {
      try {
        return MatrixUtils.transformRect(
          r.getTransformTo(null),
          Offset.zero & r.size,
        );
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  var imageCount = 0;
  final images = <Rect>[];
  final seenBoxes = <String>{};

  void visit(
    Element e, {
    required bool inTap,
    required bool inIcon,
    required Rect clip,
    required bool scrolled,
    int? stackIndex,
  }) {
    final w = e.widget;
    if (w is Offstage && w.offstage) return;
    if (w is Visibility && !w.visible) return;
    if (w is Opacity && w.opacity < 0.05) return;
    if (w is TickerMode && !w.enabled) return; // routes below the top one
    if (w.runtimeType.toString().startsWith('_ModalScopeStatus')) {
      final route = (w as dynamic).route as Route<dynamic>;
      if (!route.isCurrent) return;
    }
    var c = clip;
    final ro = e.renderObject;
    if (ro is RenderViewportBase ||
        ro is RenderClipRect ||
        ro is RenderClipRRect) {
      final cr = rectOf(e);
      if (cr != null &&
          e.renderObject == ro &&
          (w is Viewport ||
              w is ShrinkWrappingViewport ||
              w is ClipRect ||
              w is ClipRRect)) {
        c = c.intersect(cr);
      }
    }
    final sc =
        scrolled ||
        (w is Scrollable &&
            axisDirectionToAxis(w.axisDirection) == Axis.vertical);
    final tap = isTappable(w);
    final r =
        (tap ||
            w is RichText ||
            w is Icon ||
            w is Image ||
            w is DecoratedBox ||
            w is Container ||
            w is Material)
        ? rectOf(e)
        : null;
    bool vis(Rect? r) =>
        r != null &&
        r.width > 0.5 &&
        r.height > 0.5 &&
        r.intersect(c).width > r.width * 0.5 &&
        r.intersect(c).height > r.height * 0.5;

    final present =
        r != null &&
        r.width > 0.5 &&
        r.height > 0.5 &&
        r.left < screen.right - 1 &&
        r.right > 1;
    final on = vis(r);
    if (present) {
      if (tap && w is! GestureDetector) {
        if (!inTap) {
          final label = textInside(e);
          final framed =
              w is OutlinedButton ||
              w is FilledButton ||
              w is ElevatedButton ||
              w is ChoiceChip ||
              w is FilterChip ||
              w is Switch ||
              w is IconButton ||
              w is NavigationDestination ||
              e.findAncestorWidgetOfExactType<SegmentedButton<Object?>>() !=
                  null ||
              e.findAncestorWidgetOfExactType<NavigationBar>() != null ||
              _onShapedMaterial(e) ||
              _holdsToggle(e);
          out.add(
            Seen(
              kind: 'button',
              key: label,
              rect: r,
              tappable: true,
              framed: framed,
              element: e,
              label: label,
              pinned: !sc,
              onScreen: on,
            ),
          );
        }
      } else if (w is RichText && !inIcon) {
        final ro = e.renderObject! as RenderParagraph;
        final txt = _clip(ro.text.toPlainText());
        // The words themselves, not the paragraph's box: a credit line in a
        // full-width box and the same line in a tight box look the same.
        final boxes = ro.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: ro.text.toPlainText().length,
          ),
        );
        var tr = r;
        if (boxes.isNotEmpty) {
          var ink = boxes.first.toRect();
          for (final b in boxes.skip(1)) {
            ink = ink.expandToInclude(b.toRect());
          }
          tr = MatrixUtils.transformRect(ro.getTransformTo(null), ink);
        }
        if (txt.isNotEmpty) {
          final st = _firstStyle(ro.text);
          final fs = st?.fontSize;
          out.add(
            Seen(
              kind: 'text',
              key: txt,
              rect: tr,
              fontSize: fs == null ? null : ro.textScaler.scale(fs),
              weight: st?.fontWeight?.value,
              color: st?.color?.toARGB32(),
              inTap: inTap,
              overImage: images.any((i) => i.contains(tr.center)),
              pinned: !sc,
              onScreen: on,
            ),
          );
        }
      } else if (w is Icon && w.icon != null) {
        out.add(
          Seen(
            kind: 'icon',
            key: 'icon ${w.icon!.codePoint.toRadixString(16)}',
            rect: r,
            fontSize: r.height,
            color: w.color?.toARGB32(),
            inTap: inTap,
            pinned: !sc,
            onScreen: on,
          ),
        );
      } else if (w is Image) {
        images.add(r);
        out.add(
          Seen(
            kind: 'image',
            key: 'picture ${imageCount++}',
            rect: r,
            pinned: !sc,
            onScreen: on,
          ),
        );
      } else if (w is DecoratedBox || w is Container || w is Material) {
        BoxDecoration? d;
        double? radius;
        String? border;
        int? fill;
        if (w is DecoratedBox && w.decoration is BoxDecoration) {
          d = w.decoration as BoxDecoration;
        } else if (w is Container && w.decoration is BoxDecoration) {
          d = w.decoration! as BoxDecoration;
        }
        if (d != null) {
          final br = d.borderRadius;
          if (br is BorderRadius) radius = br.topLeft.x;
          if (d.shape == BoxShape.circle) radius = r.width / 2;
          final b = d.border;
          if (b is Border &&
              b.top.style != BorderStyle.none &&
              b.top.width > 0) {
            border = '${b.top.width} ${_hex(b.top.color)}';
          }
          fill = d.color?.toARGB32();
        } else if (w is Material && w.type == MaterialType.card) {
          final s = w.shape;
          if (s is RoundedRectangleBorder) {
            final br = s.borderRadius;
            if (br is BorderRadius) radius = br.topLeft.x;
            if (s.side.style != BorderStyle.none && s.side.width > 0) {
              border = '${s.side.width} ${_hex(s.side.color)}';
            }
          }
          fill = w.color?.toARGB32();
        }
        // Only boxes a person can see as a box: an edge, or a rounded fill.
        if (border != null ||
            (fill != null && (fill >> 24) > 0x20 && radius != null)) {
          final label = textInside(e);
          final id = '$label@${r.left.round()},${r.top.round()}';
          if (seenBoxes.add(id)) {
            out.add(
              Seen(
                kind: 'box',
                key: 'box[${_clip(label, 30)}]',
                rect: r,
                radius: radius,
                border: border,
                fill: fill,
                inTap: inTap,
                overImage:
                    images.any((i) => i.contains(r.center)) && r.width < 200,
                label: label,
                pinned: !sc,
                onScreen: on,
              ),
            );
          }
        }
      }
    }
    var kids = <Element>[];
    e.visitChildren(kids.add);
    final idx = w is IndexedStack ? w.index : stackIndex;
    if (idx != null && kids.length > 1) {
      // Only the shown tab is seen; the others are kept but not painted.
      kids = idx >= kids.length ? <Element>[] : [kids[idx]];
    }
    final passIndex =
        idx != null && kids.length <= 1 && w is! RenderObjectWidget
        ? idx
        : (w is IndexedStack ? idx : null);
    for (final ch in kids) {
      visit(
        ch,
        inTap: inTap || (tap && w is! GestureDetector),
        inIcon: inIcon || w is Icon,
        clip: c,
        scrolled: sc,
        stackIndex: passIndex,
      );
    }
  }

  visit(
    t.binding.rootElement!,
    inTap: false,
    inIcon: false,
    clip: screen,
    scrolled: false,
  );
  return out;
}
