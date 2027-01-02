import 'package:material_ui/material_ui.dart';

import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';
import 'screen_shape.dart';

/// Shows a Sanskrit verse so a line never breaks in the middle of a pada.
///
/// The data holds one half-verse per line. When a half-verse fits the screen
/// it stays on one line; when it does not, it is split into its two padas
/// (quarter-verses), which is how printed editions break a verse.
class SanskritText extends StatelessWidget {
  const SanskritText(
    this.text, {
    super.key,
    required this.style,
    this.selectable = false,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final bool selectable;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final base = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, constraints) {
        final max = constraints.maxWidth;
        bool fits(String line) {
          final painter = TextPainter(
            text: TextSpan(text: line, style: base),
            textDirection: direction,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final ok = painter.width <= max;
          painter.dispose();
          return ok;
        }

        final lines = <String>[];
        for (final line in text.split('\n')) {
          if (!max.isFinite || fits(line)) {
            lines.add(line);
          } else {
            lines.addAll(splitPadas(line));
          }
        }
        final shown = lines.join('\n');
        return selectable
            ? SelectableText(shown, style: style)
            : Text(shown, style: style, textAlign: textAlign);
      },
    );
  }
}

/// Splits a half-verse into its two padas. Returns the line unchanged when no
/// good break is found (for example roman text with no space near the middle).
List<String> splitPadas(String line) {
  final trimmed = line.trimRight();
  final units = _syllableEnds(trimmed);
  // A line of 12 syllables or fewer is already one pada (the long trishtubh
  // verses of chapter 11 are stored one pada per line).
  if (units.length <= 12) return [line];
  final half = (units.length / 2).round();

  // Prefer a space within one syllable of the middle.
  int? best;
  var bestDistance = 2;
  for (var i = 0; i < trimmed.length; i++) {
    if (trimmed[i] != ' ') continue;
    final before = units.where((end) => end <= i).length;
    final distance = (before - half).abs();
    if (distance < bestDistance) {
      bestDistance = distance;
      best = i;
    }
  }
  if (best != null) {
    return [trimmed.substring(0, best), trimmed.substring(best + 1)];
  }

  // No space: break inside the sandhi compound after the middle syllable,
  // keeping any dead consonants (consonant + virama) with the left part,
  // as printed editions do (भ्रातॄन् | पुत्रान्).
  if (!_isIndic(trimmed)) return [line];
  var cut = units[half - 1];
  while (cut < trimmed.length) {
    if (trimmed.codeUnitAt(cut) == 0x09CE) {
      cut += 1; // Bengali khanda ta, a dead t
    } else if (cut + 1 < trimmed.length &&
        _isVirama(trimmed.codeUnitAt(cut + 1))) {
      cut += 2;
    } else {
      break;
    }
  }
  if (cut >= trimmed.length || cut <= 0) return [line];
  return [trimmed.substring(0, cut), trimmed.substring(cut)];
}

/// How many syllables a line of Sanskrit has.
int syllableCount(String line) => _syllableEnds(line).length;

/// The index just after each syllable (akshara) in [s], so a break at one of
/// these indices never splits a syllable. Devanagari and Bengali count one
/// syllable per vowel sound: an independent vowel, or a consonant that is not
/// followed by a virama, plus its vowel signs and marks. Roman letters count
/// vowel groups.
List<int> _syllableEnds(String s) {
  final ends = <int>[];
  final units = s.codeUnits;
  if (_isIndic(s)) {
    for (var i = 0; i < units.length; i++) {
      final c = units[i];
      final consonant = _isConsonant(c);
      if (!consonant && !_isIndependentVowel(c)) continue;
      if (consonant && i + 1 < units.length && _isVirama(units[i + 1])) {
        continue;
      }
      var j = i + 1;
      while (j < units.length && _isMark(units[j])) {
        j++;
      }
      ends.add(j);
    }
  } else {
    final vowels = RegExp('[aāiīuūṛṝḷeoAĀIĪUŪṚṜEO]+');
    for (final m in vowels.allMatches(s)) {
      ends.add(m.end);
    }
  }
  return ends;
}

bool _isIndic(String s) => s.codeUnits.any((c) => (c >= 0x0900 && c <= 0x09FF));

bool _isVirama(int c) => c == 0x094D || c == 0x09CD;

bool _isConsonant(int c) =>
    (c >= 0x0915 && c <= 0x0939) ||
    (c >= 0x0958 && c <= 0x095F) ||
    (c >= 0x0995 && c <= 0x09B9) ||
    (c >= 0x09DC && c <= 0x09DF);

bool _isIndependentVowel(int c) =>
    (c >= 0x0904 && c <= 0x0914) ||
    (c >= 0x0960 && c <= 0x0961) ||
    (c >= 0x0985 && c <= 0x0994) ||
    (c >= 0x09E0 && c <= 0x09E1);

/// Vowel signs, anusvara, visarga, candrabindu and nukta: they belong to the
/// syllable before them.
bool _isMark(int c) =>
    (c >= 0x0900 && c <= 0x0903) ||
    (c >= 0x093A && c <= 0x094C) ||
    (c >= 0x094E && c <= 0x094F) ||
    (c >= 0x0962 && c <= 0x0963) ||
    (c >= 0x0981 && c <= 0x0983) ||
    (c >= 0x09BC && c <= 0x09CC) ||
    c == 0x09D7 ||
    (c >= 0x09E2 && c <= 0x09E3);

/// The Sanskrit verse under its meaning: by default only its first line (the
/// first pada), with "Show full verse" to open it in place. The choice is
/// remembered (AppState.fullSanskrit), so a chanter opens it once.
class SanskritBlock extends StatelessWidget {
  const SanskritBlock(
    this.text, {
    super.key,
    required this.style,
    this.selectable = false,
    this.toggleSize = 15,
  });

  final String text;
  final TextStyle style;
  final bool selectable;
  final double toggleSize;

  @override
  Widget build(BuildContext context) {
    // A tablet has room for the whole verse, always open (D109).
    if (ScreenShape.of(context).tablet) {
      return SanskritText(text, style: style, selectable: selectable);
    }
    final state = AppScope.state(context);
    final l10n = context.l10n;
    final full = state.fullSanskrit;
    final firstLine = text.split('\n').first;
    final collapsible =
        firstLine.trim() != text.trim() || splitPadas(firstLine).length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (full || !collapsible)
          SanskritText(text, style: style, selectable: selectable)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              // The first half-verse when it fits on one line, else its
              // first pada.
              final line = '$firstLine …';
              final painter = TextPainter(
                text: TextSpan(
                  text: line,
                  style: DefaultTextStyle.of(context).style.merge(style),
                ),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
                maxLines: 1,
              )..layout();
              final fits = painter.width <= constraints.maxWidth;
              painter.dispose();
              return Text(
                fits ? line : '${splitPadas(firstLine).first} …',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              );
            },
          ),
        if (collapsible)
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Palette.teal,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 48),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: TextStyle(
                fontFamily: bodyFontOf(context),
                fontSize: toggleSize,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () => state.fullSanskrit = !full,
            icon: Icon(full ? Icons.expand_less : Icons.expand_more, size: 20),
            label: Text(full ? l10n.showLessVerse : l10n.showFullVerse),
          ),
      ],
    );
  }
}
