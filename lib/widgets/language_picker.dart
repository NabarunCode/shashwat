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
        Text(
          context.l10n.languageLabel,
          style: const TextStyle(fontSize: 15, color: Palette.muted),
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
