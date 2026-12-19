import 'models.dart';

/// What to show for a verse in a translation mode.
class VerseText {
  const VerseText(
    this.text, {
    this.isRoman = false,
    this.fallbackFrom,
    this.isWords = false,
    this.sourceId,
  });

  final String? text;

  /// True when [text] is Sanskrit in roman letters (shown in italics).
  final bool isRoman;

  /// Set when the text came from another language or mode because the asked
  /// one is missing, for example "en" when Bengali has no translation yet.
  final String? fallbackFrom;

  /// Source id of a translation, for its credit line (translation_sources).
  final String? sourceId;

  /// True for the word-by-word mode, so an empty result can say so.
  final bool isWords;

  bool get isEmpty => text == null || text!.isEmpty;
}

/// Picks the text for [mode] in [lang], falling back step by step:
/// asked language, then English; Everyday to Plain to Faithful and back.
VerseText textFor(Verse v, TranslationMode mode, ContentLanguage lang) {
  switch (mode) {
    case TranslationMode.sanskrit:
      return VerseText(v.iast ?? v.devanagari, isRoman: v.iast != null);
    case TranslationMode.word:
      if (v.words.isEmpty) return const VerseText(null, isWords: true);
      final parts = v.words.map((w) {
        final m = w.meaning[lang.name] ?? w.meaning['en'] ?? '';
        return m.isEmpty ? w.sa : '${w.sa} $m';
      });
      return VerseText(parts.join(' · '), isWords: true);
    case TranslationMode.faithful:
    case TranslationMode.plain:
    case TranslationMode.everyday:
    case TranslationMode.classic:
      // "classic" is a public-domain translation (Besant, 1922), used last
      // when the project's own translation is not ready yet.
      final order = switch (mode) {
        TranslationMode.everyday => [
          'everyday',
          'plain',
          'faithful',
          'classic',
        ],
        TranslationMode.plain => ['plain', 'faithful', 'everyday', 'classic'],
        TranslationMode.classic => ['classic'],
        _ => ['faithful', 'plain', 'everyday', 'classic'],
      };
      final langs = {lang.name, 'en'};
      for (final l in langs) {
        final t = v.translations[l];
        if (t == null) continue;
        for (final m in order) {
          final s = t[m];
          if (s != null) {
            return VerseText(
              s,
              // The 1922 translation is English by nature: no fallback note.
              fallbackFrom: mode == TranslationMode.classic
                  ? null
                  : (l != lang.name ? l : (m != mode.name ? m : null)),
              sourceId: v.translationSources[l]?[m],
            );
          }
        }
      }
      return const VerseText(null);
  }
}

/// Text for a group of verses read as one card: each verse's text in order.
VerseText textForGroup(
  List<Verse> group,
  TranslationMode mode,
  ContentLanguage lang,
) {
  if (group.length == 1) return textFor(group.first, mode, lang);
  final parts = [for (final v in group) textFor(v, mode, lang)];
  final present = parts.where((p) => !p.isEmpty).toList();
  if (present.isEmpty) return parts.first;
  final sep = switch (mode) {
    TranslationMode.sanskrit => '\n',
    TranslationMode.word => ' · ',
    _ => ' ',
  };
  return VerseText(
    present.map((p) => p.text).join(sep),
    isRoman: present.first.isRoman,
    isWords: present.first.isWords,
    fallbackFrom: present
        .map((p) => p.fallbackFrom)
        .firstWhere((f) => f != null, orElse: () => null),
    sourceId: present.first.sourceId,
  );
}

/// Each verse's own Plain meaning in [lang], the text its audio was timed
/// on (D82), for marking the word being read.
Map<String, String> plainsOf(Iterable<Verse> verses, ContentLanguage lang) => {
  for (final v in verses) v.id: ?v.translations[lang.name]?['plain'],
};
