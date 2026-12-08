/// Data model for the bundled verse file. The JSON format is documented in
/// docs/verse-data-format.md. Every field except id, chapter and verse may be
/// missing or null, and the app must still show the verse.
library;

/// The five ways a verse can be shown, in the order of the switch.
/// Classic is the public-domain 1922 translation (Annie Besant), shown as
/// its own chip (D23).
enum TranslationMode { sanskrit, word, faithful, plain, everyday, classic }

/// UI and content languages at launch.
enum ContentLanguage { en, hi, bn }

class Chapter {
  const Chapter({
    required this.number,
    required this.verseCount,
    this.wisdomCount,
    this.nameSa,
    this.nameIast,
    this.nameBengali,
    this.names = const {},
  });

  final int number;
  final int verseCount;

  /// Verses on the Wisdom path (null when the data does not say).
  final int? wisdomCount;
  final String? nameSa;
  final String? nameIast;
  final String? nameBengali;
  final Map<String, String> names;

  /// A name in [lang], else English, else the roman Sanskrit name.
  String displayName(ContentLanguage lang) =>
      names[lang.name] ??
      // Bengali and Hindi readers know the traditional yoga names (D23).
      switch (lang) {
        ContentLanguage.bn => nameBengali,
        ContentLanguage.hi => nameSa,
        ContentLanguage.en => null,
      } ??
      names['en'] ??
      nameIast ??
      'Chapter $number';

  factory Chapter.fromJson(Map<String, dynamic> j) => Chapter(
    number: j['number'] as int,
    verseCount: (j['verse_count'] as int?) ?? 0,
    nameSa: j['name_sa'] as String?,
    nameIast: j['name_iast'] as String?,
    nameBengali: j['name_bengali'] as String?,
    names: _stringMap(j['name']),
  );
}

class WordMeaning {
  const WordMeaning(this.sa, this.meaning);
  final String sa;
  final Map<String, String> meaning;

  factory WordMeaning.fromJson(Map<String, dynamic> j) =>
      WordMeaning(j['sa'] as String? ?? '', _stringMap(j['meaning']));
}

class Verse {
  const Verse({
    required this.id,
    required this.chapter,
    required this.verse,
    this.verseEnd,
    this.extra = false,
    this.kind,
    this.wisdom,
    this.groupStart,
    this.groupEnd,
    this.speaker,
    this.speakerLine,
    this.devanagari,
    this.bengali,
    this.iast,
    this.words = const [],
    this.translations = const {},
    this.translationSources = const {},
    this.passageStart,
    this.passageEnd,
    this.pictureMotif,
    this.sources = const [],
  });

  /// "2.58", or "1.4-6" for verses that editions print together.
  final String id;
  final int chapter;
  final int verse;
  final int? verseEnd;

  /// True for verses outside the standard 700 (for example 13.0).
  final bool extra;

  /// "teaching", "question" or "narration".
  final String? kind;

  /// True when the verse is on the Wisdom reading path. Null when the data
  /// does not say.
  final bool? wisdom;

  /// Verses read together as one card, e.g. 1.4 to 1.6. Null when alone.
  final String? groupStart;
  final String? groupEnd;

  bool get isGrouped => groupStart != null && groupEnd != null;
  final String? speaker;
  final String? speakerLine;
  final String? devanagari;
  final String? bengali;
  final String? iast;
  final List<WordMeaning> words;

  /// language code -> mode name (faithful, plain, everyday) -> text.
  final Map<String, Map<String, String>> translations;

  /// language code -> mode name -> source id, for the credit line.
  final Map<String, Map<String, String>> translationSources;
  final String? passageStart;
  final String? passageEnd;
  final String? pictureMotif;
  final List<String> sources;

  bool get hasPassage => passageStart != null && passageEnd != null;

  /// Sort key that keeps 2.9 before 2.10.
  int get order => chapter * 1000 + verse;

  /// The verse in the script that suits [lang]: Bengali script for Bengali,
  /// roman letters for English, Devanagari otherwise. Falls back to whatever
  /// exists.
  String? sanskritFor(ContentLanguage lang) => switch (lang) {
    ContentLanguage.bn => bengali ?? devanagari ?? iast,
    ContentLanguage.en => devanagari ?? iast,
    ContentLanguage.hi => devanagari ?? iast,
  };

  factory Verse.fromJson(Map<String, dynamic> j) {
    final passage = j['passage'];
    final picture = j['picture'];
    final rawTranslations = j['translations'];
    final translations = _nestedStringMap(rawTranslations);
    final translationSources = _nestedStringMap(j['translation_sources']);
    return Verse(
      id: j['id'] as String,
      chapter: j['chapter'] as int,
      verse: j['verse'] as int,
      verseEnd: j['verse_end'] as int?,
      extra: j['extra'] == true,
      kind: j['kind'] as String?,
      wisdom: j['wisdom'] as bool?,
      groupStart: j['group'] is Map ? j['group']['start'] as String? : null,
      groupEnd: j['group'] is Map ? j['group']['end'] as String? : null,
      speaker: j['speaker'] as String?,
      speakerLine: _nonEmpty(j['speaker_line']),
      devanagari: _nonEmpty(j['devanagari']),
      bengali: _nonEmpty(j['bengali']),
      iast: _nonEmpty(j['iast']),
      words: [
        for (final w in (j['words'] as List? ?? const []))
          if (w is Map<String, dynamic>) WordMeaning.fromJson(w),
      ],
      translations: translations,
      translationSources: translationSources,
      passageStart: passage is Map ? passage['start'] as String? : null,
      passageEnd: passage is Map ? passage['end'] as String? : null,
      pictureMotif: picture is Map ? picture['motif'] as String? : null,
      sources: [
        for (final s in (j['sources'] as List? ?? const []))
          if (s is String)
            s
          else if (s is Map && s['source'] is String)
            s['source'] as String,
      ],
    );
  }
}

class SourceNote {
  const SourceNote(this.id, this.title, this.licence, {this.credit});
  final String id;
  final String title;
  final String licence;

  /// Short credit shown under a translation, e.g. "Annie Besant, 1922".
  /// Falls back to the title up to its first comma.
  final String? credit;

  String get shortCredit => credit ?? title.split(',').first;

  factory SourceNote.fromJson(Map<String, dynamic> j) => SourceNote(
    j['id'] as String,
    j['title'] as String? ?? j['name'] as String? ?? '',
    j['licence'] as String? ?? '',
    credit: _nonEmpty(j['credit']),
  );
}

String? _nonEmpty(Object? v) => v is String && v.trim().isNotEmpty
    // A no-break space keeps a danda from wrapping onto a line of its own.
    ? v.replaceAll(' ।', '\u00A0।').replaceAll(' ॥', '\u00A0॥')
    : null;

Map<String, Map<String, String>> _nestedStringMap(Object? v) {
  final out = <String, Map<String, String>>{};
  if (v is Map) {
    v.forEach((k, inner) {
      final m = _stringMap(inner);
      if (m.isNotEmpty) out[k as String] = m;
    });
  }
  return out;
}

/// Keeps only non-empty string values, so null translations count as missing.
Map<String, String> _stringMap(Object? v) {
  if (v is! Map) return const {};
  return {
    for (final e in v.entries)
      if (e.value is String && (e.value as String).trim().isNotEmpty)
        e.key as String: e.value as String,
  };
}
