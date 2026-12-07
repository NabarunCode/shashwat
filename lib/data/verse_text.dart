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
              fallbackFrom: l != lang.name ? l : (m != mode.name ? m : null),
              sourceId: v.translationSources[l]?[m],
            );
          }
        }
      }
      return const VerseText(null);
  }
}
