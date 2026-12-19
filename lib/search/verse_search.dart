import 'dart:typed_data';

import '../data/models.dart';
import '../data/verse_library.dart';
import '../data/verse_text.dart';

/// Offline verse search (D85): a verse number ("2.47", "২.৪৭", "2 47"), or
/// a word at the start of a word in the Plain meaning of the reader's
/// language, then in English, the Sanskrit (any script, with or without
/// marks) and the word meanings.
///
/// Speed first (D86): the text is folded once per language into one flat
/// list, so each key press is a scan over about 650 short strings with no
/// allocation per verse. test/search_perf_test.dart holds the budget.
class VerseSearch {
  VerseSearch._(this.library);

  static final _cache = Expando<VerseSearch>();

  /// One index per library, kept for the life of the app.
  static VerseSearch of(VerseLibrary library) =>
      _cache[library] ??= VerseSearch._(library);

  final VerseLibrary library;
  late final List<Verse> _groups = [
    for (final v in library.verses)
      if (library.groupOf(v).first.id == v.id) v,
  ];
  final _own = <ContentLanguage, List<String>>{};
  final _rest = <ContentLanguage, List<String>>{};

  /// IAST letters with marks, upper and lower case, to plain lower case.
  static final Map<int, int> _marks = {
    for (final e in const {
      'āĀ': 'a',
      'īĪ': 'i',
      'ūŪ': 'u',
      'ṛṚṝṜ': 'r',
      'ḷḶ': 'l',
      'ṅṄñÑṇṆ': 'n',
      'ṭṬ': 't',
      'ḍḌ': 'd',
      'śŚṣṢ': 's',
      'ṃṂṁṀ': 'm',
      'ḥḤ': 'h',
    }.entries)
      for (final c in e.key.codeUnits) c: e.value.codeUnitAt(0),
  };

  /// Lower case, Western digits, IAST marks dropped, one code unit for
  /// one, so a match in the folded text sits at the same place in the
  /// original. A plain loop: this runs over about 180,000 letters per
  /// language when the index is built (D86).
  static String fold(String s) {
    final out = Uint16List(s.length);
    for (var i = 0; i < s.length; i++) {
      var c = s.codeUnitAt(i);
      if (c < 0x80) {
        if (c >= 0x41 && c <= 0x5A) c += 32;
      } else if (c >= 0x0966 && c <= 0x096F) {
        c -= 0x0966 - 0x30; // Devanagari digits
      } else if (c >= 0x09E6 && c <= 0x09EF) {
        c -= 0x09E6 - 0x30; // Bengali digits
      } else if (c < 0x0900 || c >= 0x1E00) {
        c = _marks[c] ?? (c >= 0xC0 && c <= 0xDE ? c + 32 : c);
      }
      out[i] = c;
    }
    return String.fromCharCodes(out);
  }

  /// True for a letter, digit or vowel sign: Latin, Devanagari, Bengali.
  static bool _wordChar(int c) =>
      (c >= 0x61 && c <= 0x7A) ||
      (c >= 0x30 && c <= 0x39) ||
      (c >= 0xC0 && c <= 0x24F) ||
      (c >= 0x1E00 && c <= 0x1EFF) ||
      (c >= 0x0900 && c <= 0x0963) ||
      (c >= 0x0966 && c <= 0x09FF);

  /// Where [q] (already folded) starts a word in [text], or -1, so "anger"
  /// skips "dangerous" and "রাগ" skips "অনুরাগ".
  static int wordStart(String text, String q) {
    if (q.isEmpty) return -1;
    var i = text.indexOf(q);
    while (i >= 0) {
      if (i == 0 || !_wordChar(text.codeUnitAt(i - 1))) return i;
      i = text.indexOf(q, i + 1);
    }
    return -1;
  }

  static final _number = RegExp(r'^(\d{1,2})\s*[.:\s]\s*(\d{1,3})$');

  String _plain(Verse v, ContentLanguage lang) =>
      textForGroup(library.groupOf(v), TranslationMode.plain, lang).text ?? '';

  String _ownText(Verse v, ContentLanguage lang) => fold(_plain(v, lang));

  String _restText(Verse v, ContentLanguage lang) => fold(
    [
      if (lang != ContentLanguage.en) _plain(v, ContentLanguage.en),
      for (final g in library.groupOf(v)) ...[
        g.iast ?? '',
        g.devanagari ?? '',
        g.bengali ?? '',
        for (final w in g.words) '${w.sa} ${w.meaning[lang.name] ?? ''}',
      ],
    ].join(' '),
  );

  /// True once [lang]'s index is built.
  bool ready(ContentLanguage lang) => _own.containsKey(lang);

  final _building = <ContentLanguage, Future<void>>{};

  /// Verses per slice of the background build: well under a millisecond of
  /// work each, so a frame is never held up (D86).
  static const slice = 10;

  /// How long each slice of the last background build took, for the
  /// speed test.
  final sliceTimes = <Duration>[];

  /// Builds [lang]'s index a slice at a time between frames, so the screen
  /// never waits for it (D86). The Chapters page starts this when it
  /// opens; it is done long before the first key press.
  Future<void> warmInBackground(ContentLanguage lang) {
    if (ready(lang)) return Future.value();
    return _building[lang] ??= () async {
      final own = <String>[], rest = <String>[];
      sliceTimes.clear();
      for (var i = 0; i < _groups.length; i += slice) {
        await Future<void>.delayed(Duration.zero);
        if (ready(lang)) return; // a search built it meanwhile
        final sw = Stopwatch()..start();
        for (final v in _groups.skip(i).take(slice)) {
          own.add(_ownText(v, lang));
          rest.add(_restText(v, lang));
        }
        sliceTimes.add(sw.elapsed);
      }
      _own[lang] = own;
      _rest[lang] = rest;
    }();
  }

  /// Builds [lang]'s index now, if a search comes before the background
  /// build is done.
  void warm(ContentLanguage lang) {
    _own[lang] ??= [for (final v in _groups) _ownText(v, lang)];
    _rest[lang] ??= [for (final v in _groups) _restText(v, lang)];
  }

  /// Verses (the first of each linked group) that match, best first:
  /// the reader's language, then the rest, each in book order.
  List<Verse> run(String query, ContentLanguage lang) {
    final q = fold(query.trim());
    if (q.isEmpty) return const [];
    final num = _number.firstMatch(q);
    if (num != null) {
      final c = int.parse(num.group(1)!), n = int.parse(num.group(2)!);
      for (final v in library.verses) {
        if (v.chapter == c && n >= v.verse && n <= (v.verseEnd ?? v.verse)) {
          return [library.groupOf(v).first];
        }
      }
      return const [];
    }
    // One letter matches most verses and says little: wait for two.
    if (q.length < 2) return const [];
    warm(lang);
    final own = _own[lang]!, rest = _rest[lang]!;
    final first = <Verse>[], second = <Verse>[];
    for (var i = 0; i < _groups.length; i++) {
      if (wordStart(own[i], q) >= 0) {
        first.add(_groups[i]);
      } else if (wordStart(rest[i], q) >= 0) {
        second.add(_groups[i]);
      }
    }
    return [...first, ...second];
  }
}
