import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../audio/word_times.dart';
import '../theme.dart';
import 'follow_spoken.dart';
import 'swipe_effect.dart';

/// One run of a meaning text: verses' words, or a label between them.
class SpokenPiece {
  const SpokenPiece(this.text, {this.style, this.plains});

  final String text;
  final TextStyle? style;

  /// Plain meaning of each verse whose words are in [text], in the language
  /// Listen reads, as the audio was timed on (D82); null for labels. A word
  /// is marked only where that verse's words appear here unchanged, whole
  /// or with the speaker's "Arjuna said:" left out at the start.
  final Map<String, String>? plains;
}

/// The tint behind the word being read (D82): bright saffron, stronger on
/// the dark page; the word keeps its own colour.
Color spokenTint({required bool dark}) =>
    const Color(0xFFF5A83A).withValues(alpha: dark ? 0.34 : 0.42);

/// Opacity of words not read yet while a verse is read aloud (D82). The
/// text stays at least 4.5:1 on the page (test/spoken_text_test.dart).
const spokenAheadAlpha = 0.66;

/// A meaning text whose words light up while Listen reads it (D82): a soft
/// saffron tint slides from word to word, and the words not read yet are a
/// little softer. Costs nothing until Listen reads this verse; then only
/// this text repaints, a few times a second.
class SpokenText extends StatelessWidget {
  const SpokenText({
    super.key,
    required this.pieces,
    required this.lang,
    required this.style,
    this.textAlign = TextAlign.start,
  });

  final List<SpokenPiece> pieces;

  /// The language of the words shown (content language name, "en").
  final String lang;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final listen = ListenScope.of(context);
    if (listen == null) return _plain();
    // The page scrolls along with the word (D100).
    FollowSpoken.of(context)?.attach((word) => _locate(word) != null);
    return ValueListenableBuilder<SpokenWord?>(
      valueListenable: listen.spokenWord,
      builder: (context, word, _) {
        final mark = word == null ? null : _locate(word);
        if (mark == null) return _plain();
        return _Marked(
          pieces: pieces,
          style: style,
          mark: mark,
          textAlign: textAlign,
        );
      },
    );
  }

  Widget _plain() => Text.rich(
    TextSpan(
      style: style,
      children: [
        // Each run carries the full style, as a plain Text's one span does
        // (the design lock reads the size off the first run with text).
        for (final p in pieces)
          TextSpan(text: p.text, style: style.merge(p.style)),
      ],
    ),
    style: style,
    textAlign: textAlign,
  );

  /// Character range of [word] in this text, or null (tests).
  @visibleForTesting
  (int, int)? debugRange(SpokenWord word) {
    final m = _locate(word);
    return m == null ? null : (m.start, m.end);
  }

  /// Where [word] is in this text, or null when it is not shown here.
  _Mark? _locate(SpokenWord word) {
    if (word.lang != lang) return null;
    var offset = 0;
    for (final (i, p) in pieces.indexed) {
      final plain = p.plains?[word.verseId];
      if (plain != null) {
        final hit = _find(
          _words.allMatches(plain).map((m) => m.group(0)!).toList(),
          _words.allMatches(p.text).toList(),
          word.index,
        );
        if (hit != null) {
          return _Mark(
            piece: i,
            start: offset + hit.start,
            end: offset + hit.end,
          );
        }
      }
      offset += p.text.length;
    }
    return null;
  }

  /// Word [index] of [plain] inside [shown]: where the verse's words run
  /// unchanged, or (at the very start) its last words after a left-out
  /// speaker line.
  static Match? _find(List<String> plain, List<Match> shown, int index) {
    if (index >= plain.length) return null;
    bool runs(int at, int skip) {
      if (at + plain.length - skip > shown.length) return false;
      for (var k = skip; k < plain.length; k++) {
        if (shown[at + k - skip].group(0) != plain[k]) return false;
      }
      return true;
    }

    for (var at = 0; at < shown.length; at++) {
      if (runs(at, 0)) return shown[at + index];
    }
    for (var skip = 1; skip < plain.length && skip <= 6; skip++) {
      if (runs(0, skip)) return index < skip ? null : shown[index - skip];
    }
    return null;
  }

  static final _words = RegExp(r'\S+');
}

class _Mark {
  const _Mark({required this.piece, required this.start, required this.end});

  /// Index of the piece being read.
  final int piece;

  /// The word, as character offsets in the whole text.
  final int start;
  final int end;
}

class _Marked extends StatefulWidget {
  const _Marked({
    required this.pieces,
    required this.style,
    required this.mark,
    required this.textAlign,
  });

  final List<SpokenPiece> pieces;
  final TextStyle style;
  final TextAlign textAlign;
  final _Mark mark;

  @override
  State<_Marked> createState() => _MarkedState();
}

class _MarkedState extends State<_Marked> with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );
  Rect? _from;
  Rect? _to;

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  InlineSpan _span(Color base) {
    final m = widget.mark;
    final ahead = TextStyle(color: base.withValues(alpha: spokenAheadAlpha));
    var offset = 0;
    final children = <InlineSpan>[];
    for (final (i, p) in widget.pieces.indexed) {
      if (i == m.piece) {
        // Read so far as it is; the rest of this verse a little softer.
        children
          ..add(
            TextSpan(
              text: p.text.substring(0, m.end - offset),
              style: widget.style.merge(p.style),
            ),
          )
          ..add(
            TextSpan(
              text: p.text.substring(m.end - offset),
              style: widget.style.merge(p.style).merge(ahead),
            ),
          );
      } else {
        children.add(
          TextSpan(text: p.text, style: widget.style.merge(p.style)),
        );
      }
      offset += p.text.length;
    }
    return TextSpan(style: widget.style, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final dts = DefaultTextStyle.of(context);
    final style = dts.style.merge(widget.style);
    final span = _span(style.color ?? Palette.textBright);
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    final reduce = reduceMotion(context);
    return LayoutBuilder(
      builder: (context, c) {
        final tp =
            TextPainter(
              text: TextSpan(style: style, children: [span]),
              textDirection: dir,
              textAlign: widget.textAlign,
              textScaler: scaler,
              textHeightBehavior: dts.textHeightBehavior,
              locale: Localizations.maybeLocaleOf(context),
            )..layout(
              // Centred words sit where the text on screen puts them: both
              // fill the width.
              minWidth: widget.textAlign == TextAlign.start ? 0 : c.maxWidth,
              maxWidth: c.maxWidth,
            );
        final boxes = tp.getBoxesForSelection(
          TextSelection(
            baseOffset: widget.mark.start,
            extentOffset: widget.mark.end,
          ),
          boxHeightStyle: ui.BoxHeightStyle.tight,
        );
        tp.dispose();
        Rect? target;
        for (final b in boxes) {
          final r = b.toRect();
          target = target == null ? r : target.expandToInclude(r);
        }
        if (target != null && target != _to) {
          _from = _to == null || reduce ? target : _current();
          _to = target;
          if (!reduce) _slide.forward(from: 0);
        }
        if (target != null) {
          FollowSpoken.of(context)?.report(this.context, target);
        }
        return CustomPaint(
          painter: _TintPainter(this, spokenTint(dark: Palette.isDark)),
          child: widget.textAlign == TextAlign.start
              ? Text.rich(span, style: widget.style)
              : SizedBox(
                  width: c.maxWidth,
                  child: Text.rich(
                    span,
                    style: widget.style,
                    textAlign: widget.textAlign,
                  ),
                ),
        );
      },
    );
  }

  Rect? _current() {
    final a = _from;
    final b = _to;
    if (a == null || b == null) return b;
    return Rect.lerp(a, b, Curves.easeOutCubic.transform(_slide.value));
  }
}

class _TintPainter extends CustomPainter {
  _TintPainter(this.state, this.color) : super(repaint: state._slide);

  final _MarkedState state;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = state._current();
    if (r == null) return;
    final h = r.height;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          r.left - h * 0.14,
          r.top + h * 0.02,
          r.right + h * 0.14,
          r.bottom + h * 0.02,
        ),
        Radius.circular(h * 0.22),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_TintPainter old) => old.color != color;
}
