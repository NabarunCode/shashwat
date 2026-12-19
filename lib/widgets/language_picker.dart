import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'first_use_hints.dart';
import 'l10n_ext.dart';
import 'reading_controls.dart';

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
      side: BorderSide(color: Palette.outline),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      onSelected: (_) => onTap(),
    );
  }
}

/// The language mark: three small tiles fanned like a hand of cards, one per
/// launch script (অ, A, अ), each in its own colour, in a square of [size].
class LanguageGlyphs extends StatelessWidget {
  const LanguageGlyphs({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) {
    final w = size * 0.3, h = size * 0.4;
    Widget tile(
      String t,
      String font,
      Color fill,
      double degrees,
      double dx,
      Alignment letter,
    ) {
      return Transform.translate(
        offset: Offset(dx * size, -size * 0.01),
        child: Transform.rotate(
          angle: degrees * math.pi / 180,
          alignment: Alignment.bottomCenter,
          child: Container(
            width: w,
            height: h,
            alignment: letter,
            padding: EdgeInsets.symmetric(horizontal: size * 0.03),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(size * 0.08),
              border: Border.all(color: Palette.surface, width: size * 0.03),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: size * 0.04,
                  offset: Offset(0, size * 0.02),
                ),
              ],
            ),
            child: Text(
              t,
              style: TextStyle(
                fontFamily: font,
                fontSize: size * 0.22,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFFFFFFF),
                height: 1,
              ),
            ),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            tile(
              'অ',
              'HindSiliguri',
              Palette.tileSaffron,
              -16,
              -0.19,
              const Alignment(-0.9, -0.3),
            ),
            tile(
              'अ',
              'Hind',
              Palette.tileViolet,
              16,
              0.19,
              const Alignment(0.9, -0.3),
            ),
            tile('A', 'Hind', Palette.tileTeal, 0, 0, Alignment.center),
          ],
        ),
      ),
    );
  }
}

/// The language button: same size and outline as the Settings button next
/// to it, showing the tilted অ A अ.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) => HintTarget(
    // A pulse and a one-line bubble on a later open (D41); never opens the
    // sheet by itself.
    kind: HintKind.language,
    child: HeaderButton(
      tooltip: context.l10n.languageLabel,
      onTap: () {
        AppScope.state(context).dismissHint(HintKind.language);
        showLanguageSheet(context);
      },
      child: LanguageGlyphs(size: headerButtonSide),
    ),
  );
}

/// The Settings button, same shape as the language and text size buttons.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => HeaderButton(
    tooltip: context.l10n.settings,
    onTap: onTap,
    child: Icon(Icons.settings_outlined, size: 26, color: Palette.text),
  );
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
