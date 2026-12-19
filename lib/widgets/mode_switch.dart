import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';

/// Modes shown now. Word and Everyday join when their text exists (D23).
const shownModes = [
  TranslationMode.sanskrit,
  TranslationMode.faithful,
  TranslationMode.plain,
  TranslationMode.classic,
];

/// Every chip must follow the chosen language. Hindi and Bengali have our
/// own Plain only (D22): their Faithful is not written yet, and 1922 is
/// Annie Besant's English (D8). So there they show Sanskrit and Plain; the
/// guard test/modes_follow_language_test.dart checks every chip has real
/// text in its language for all 701 entries.
List<TranslationMode> modesFor(ContentLanguage lang) => [
  for (final m in shownModes)
    if (lang == ContentLanguage.en ||
        m == TranslationMode.sanskrit ||
        m == TranslationMode.plain)
      m,
];

/// The mode to show in [lang]: a saved Faithful or 1922 choice reads as
/// Plain in Hindi and Bengali, and comes back on returning to English.
TranslationMode modeIn(TranslationMode m, ContentLanguage lang) =>
    modesFor(lang).contains(m) ? m : TranslationMode.plain;

/// The translation mode switch from the mockup.
class TranslationModeSwitch extends StatelessWidget {
  const TranslationModeSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final TranslationMode value;
  final ValueChanged<TranslationMode> onChanged;

  String _label(BuildContext context, TranslationMode m) => switch (m) {
    TranslationMode.sanskrit => context.l10n.modeSanskrit,
    TranslationMode.word => context.l10n.modeWord,
    TranslationMode.faithful => context.l10n.modeFaithful,
    TranslationMode.plain => context.l10n.modePlain,
    TranslationMode.everyday => context.l10n.modeEveryday,
    TranslationMode.classic => context.l10n.modeClassic,
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.tune, size: 16, color: Palette.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                context.l10n.translationMode,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Palette.muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Palette.ground,
            border: Border.all(color: Palette.outline),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              // Each segment is as wide as its label needs, so a long one
              // like "Everyday" is never squeezed or clipped.
              for (final m in modesFor(AppScope.language(context)))
                Expanded(
                  flex: _label(context, m).length + 3,
                  child: Semantics(
                    inMutuallyExclusiveGroup: true,
                    checked: m == value,
                    button: true,
                    child: Material(
                      color: m == value ? Palette.teal : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(9),
                        onTap: () => onChanged(m),
                        child: Container(
                          // 48 dp, a full tap target (D80, review M9).
                          constraints: const BoxConstraints(minHeight: 48),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _label(context, m),
                              maxLines: 1,
                              style: TextStyle(
                                // 15 px, growing with A+ up to 17
                                // (D80, review M9).
                                fontSize:
                                    (15 * AppScope.state(context).textScale)
                                        .clamp(15, 17)
                                        .toDouble(),
                                fontWeight: m == value
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: m == value
                                    ? Palette.ground
                                    : Palette.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
