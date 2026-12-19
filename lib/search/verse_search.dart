import '../data/models.dart';
import '../data/verse_library.dart';
import '../data/verse_text.dart';

/// Offline verse search (draft): a verse number ("2.47", "২.৪৭", "2 47"),
/// or words in the Plain meaning of the chosen language, English, the
/// word meanings, or the Sanskrit (any script, with or without marks).
class VerseSearch {
  VerseSearch(this.library);
  final VerseLibrary library;

  static const _digits = {
    '০': '0', '১': '1', '২': '2', '৩': '3', '৪': '4',
    '৫': '5', '৬': '6', '৭': '7', '৮': '8', '৯': '9',
    '०': '0', '१': '1', '२': '2', '३': '3', '४': '4',
    '५': '5', '६': '6', '७': '7', '८': '8', '९': '9',
  };
  static const _marks = {
    'ā': 'a', 'ī': 'i', 'ū': 'u', 'ṛ': 'r', 'ṝ': 'r', 'ḷ': 'l',
    'ṅ': 'n', 'ñ': 'n', 'ṭ': 't', 'ḍ': 'd', 'ṇ': 'n', 'ś': 's',
    'ṣ': 's', 'ṃ': 'm', 'ḥ': 'h',
  };

  static String fold(String s) {
    final b = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      b.write(_digits[ch] ?? _marks[ch] ?? ch);
    }
    return b.toString();
  }

  /// Where [q] starts a word in [text] (so "anger" skips "dangerous" and
  /// "রাগ" skips "অনুরাগ"), or -1.
  static int wordAt(String text, String q) {
    if (q.isEmpty) return -1;
    final m = RegExp(r'(?<![\p{L}\p{M}])' + RegExp.escape(q), unicode: true)
        .firstMatch(text);
    return m?.start ?? -1;
  }

  /// Verses (first of each group) that match, best first.
  List<Verse> run(String query, ContentLanguage lang) {
    final q = fold(query.trim());
    if (q.isEmpty) return const [];
    final num = RegExp(r'^(\d{1,2})\s*[.:\s]\s*(\d{1,2})$').firstMatch(q);
    if (num != null) {
      final c = int.parse(num.group(1)!), n = int.parse(num.group(2)!);
      final hit = library.verses.where(
        (v) => v.chapter == c && n >= v.verse && n <= (v.verseEnd ?? v.verse),
      );
      return hit.isEmpty ? const [] : [library.groupOf(hit.first).first];
    }
    final seen = <String>{};
    final own = <Verse>[], other = <Verse>[];
    for (final v in library.verses) {
      final first = library.groupOf(v).first;
      if (seen.contains(first.id)) continue;
      final mine = fold(textFor(v, TranslationMode.plain, lang).text ?? '');
      if (wordAt(mine, q) >= 0) {
        seen.add(first.id);
        own.add(first);
        continue;
      }
      final rest = fold([
        textFor(v, TranslationMode.plain, ContentLanguage.en).text ?? '',
        v.iast ?? '',
        v.devanagari ?? '',
        v.bengali ?? '',
        for (final w in v.words) '${w.sa} ${w.meaning[lang.name] ?? ''}',
      ].join(' '));
      if (wordAt(rest, q) >= 0) {
        seen.add(first.id);
        other.add(first);
      }
    }
    return [...own, ...other];
  }
}
