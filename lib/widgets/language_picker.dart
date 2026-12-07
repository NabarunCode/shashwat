import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';

/// Language names are always written in their own script.
const languageNames = {
  ContentLanguage.en: 'English',
  ContentLanguage.hi: 'हिन्दी',
  ContentLanguage.bn: 'বাংলা',
};

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key, this.showPhoneOption = false});

  final bool showPhoneOption;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final current = AppScope.language(context);
    final chosen = state.language;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const LanguageGlyphs(size: 30),
            const SizedBox(width: 6),
            Text(
              context.l10n.languageLabel,
              style: const TextStyle(fontSize: 15, color: Palette.muted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (showPhoneOption)
              _chip(
                context.l10n.phoneLanguage,
                chosen == null,
                () => state.language = null,
              ),
            for (final l in ContentLanguage.values)
              _chip(
                languageNames[l]!,
                showPhoneOption ? chosen == l : current == l,
                () => state.language = l,
                font: bodyFontFor(l),
              ),
          ],
        ),
      ],
    );
  }

  Widget _chip(
    String label,
    bool selected,
    VoidCallback onTap, {
    String? font,
  }) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontFamily: font,
          fontSize: 17,
          color: selected ? Palette.ground : Palette.text,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: Palette.teal,
      backgroundColor: Palette.surface,
      side: const BorderSide(color: Palette.line),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      onSelected: (_) => onTap(),
    );
  }
}

/// "অ A अ": one letter from each launch language in three colours, packed
/// into a small square so it reads as a language switch in little space.
class LanguageGlyphs extends StatelessWidget {
  const LanguageGlyphs({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) {
    final f = size * 0.42;
    TextStyle s(String font, Color c) => TextStyle(
      fontFamily: font,
      fontSize: f,
      fontWeight: FontWeight.w700,
      color: c,
      height: 1,
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Positioned(
              left: size * 0.12,
              top: size * 0.08,
              child: Text('অ', style: s('HindSiliguri', Palette.saffron)),
            ),
            Positioned(
              right: size * 0.14,
              top: size * 0.12,
              child: Text('A', style: s('Hind', Palette.teal)),
            ),
            Positioned(
              left: size * 0.32,
              bottom: size * 0.06,
              child: Text('अ', style: s('Hind', const Color(0xFFB99CFF))),
            ),
          ],
        ),
      ),
    );
  }
}

/// The "অ A अ" button that opens the language choice.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, this.big = false});
  final bool big;

  @override
  Widget build(BuildContext context) {
    final side = big ? 56.0 : 44.0;
    final shape = big
        ? RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Palette.line, width: 2),
          )
        : const CircleBorder(side: BorderSide(color: Palette.line));
    return Semantics(
      button: true,
      label: context.l10n.languageLabel,
      child: Tooltip(
        message: context.l10n.languageLabel,
        child: Material(
          color: Palette.surface,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: () => showLanguageSheet(context),
            child: Center(
              child: SizedBox.square(
                dimension: side,
                child: LanguageGlyphs(size: side),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void showLanguageSheet(BuildContext context) {
  final state = AppScope.state(context);
  final current = AppScope.language(context);
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Palette.ground,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final l in ContentLanguage.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(60),
                      backgroundColor: l == current
                          ? Palette.teal
                          : Palette.surface,
                      foregroundColor: l == current
                          ? Palette.ground
                          : Palette.text,
                      side: const BorderSide(color: Palette.line, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () {
                      state.language = l;
                      Navigator.of(sheetContext).pop();
                    },
                    child: Text(
                      languageNames[l]!,
                      style: TextStyle(
                        fontFamily: bodyFontFor(l),
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
