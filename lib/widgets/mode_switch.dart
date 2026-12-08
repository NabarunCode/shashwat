import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../theme.dart';
import 'l10n_ext.dart';

/// Modes shown now. Word and Everyday join when their text exists (D23).
const shownModes = [
  TranslationMode.sanskrit,
  TranslationMode.faithful,
  TranslationMode.plain,
  TranslationMode.classic,
];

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
            Text(
              context.l10n.tapToSwitch,
              style: TextStyle(fontSize: 12, color: Palette.muted),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Palette.ground,
            border: Border.all(color: Palette.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              // Each segment is as wide as its label needs, so a long one
              // like "Everyday" is never squeezed or clipped.
              for (final m in shownModes)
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
                          constraints: const BoxConstraints(minHeight: 40),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _label(context, m),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12,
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
