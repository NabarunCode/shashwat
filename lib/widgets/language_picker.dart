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
            const LanguageGlyphs(size: 15),
            const SizedBox(width: 6),
            Text(
              context.l10n.languageLabel,
              style: TextStyle(fontSize: 15, color: Palette.muted),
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
      side: BorderSide(color: Palette.line),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      onSelected: (_) => onTap(),
    );
  }
}

/// "অ A अ": one letter from each launch language, in a row, each in its own
/// colour, so the button reads as a language switch in any of them.
class LanguageGlyphs extends StatelessWidget {
  const LanguageGlyphs({super.key, this.size = 17});
  final double size;

  @override
  Widget build(BuildContext context) {
    TextStyle s(String font, Color c) => TextStyle(
      fontFamily: font,
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: c,
      height: 1.2,
    );
    final gap = TextSpan(text: '\u2009', style: s('Hind', Palette.muted));
    return ExcludeSemantics(
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: 'অ', style: s('HindSiliguri', Palette.saffron)),
            gap,
            TextSpan(text: 'A', style: s('Hind', Palette.teal)),
            gap,
            TextSpan(text: 'अ', style: s('Hind', Palette.violet)),
          ],
        ),
        maxLines: 1,
      ),
    );
  }
}

/// A rounded "অ A अ" button with a small globe, opening the language choice.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, this.big = false});
  final bool big;

  @override
  Widget build(BuildContext context) {
    final height = big ? 56.0 : 44.0;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(big ? 16 : 22),
      side: BorderSide(color: Palette.line, width: big ? 2 : 1),
    );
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
            child: Container(
              height: height,
              padding: EdgeInsets.symmetric(horizontal: big ? 12 : 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.language,
                    size: big ? 20 : 16,
                    color: Palette.muted,
                  ),
                  const SizedBox(width: 5),
                  LanguageGlyphs(size: big ? 19 : 16),
                ],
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
                      side: BorderSide(color: Palette.line, width: 2),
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
