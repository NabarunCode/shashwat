import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/language_picker.dart';
import '../widgets/screen_shape.dart';

/// Each language says what it gives in its own words, so nobody has to read
/// another language to find theirs.
const _invite = {
  ContentLanguage.en: 'Read and listen in English',
  ContentLanguage.hi: 'हिन्दी में पढ़ें और सुनें',
  ContentLanguage.bn: 'বাংলায় পড়ুন ও শুনুন',
};

/// First launch (D120): only the language is asked. A tap opens today's
/// verse in Simple view. Both can be changed any time.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final current = AppScope.language(context);
    final hello = [
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          l10n.appName,
          maxLines: 1,
          style: TextStyle(
            fontFamily: titleFont,
            fontFamilyFallback: titleFallback,
            fontSize: 48,
            color: Palette.saffron,
            height: 1.2,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        l10n.promiseLine,
        style: TextStyle(fontSize: 16, height: 1.35, color: Palette.muted),
      ),
    ];
    final question = [
      Text(
        l10n.welcomeTitle,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
      const SizedBox(height: 16),
      for (final l in ContentLanguage.values) ...[
        _LanguageCard(
          language: l,
          // The phone's own language (or English) stands out; nothing is
          // chosen until a tap.
          marked: l == current,
          onTap: () => state.start(l),
        ),
        const SizedBox(height: 12),
      ],
      const SizedBox(height: 4),
      Text(
        l10n.welcomeChangeLater,
        key: const ValueKey('welcome-change-later'),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, height: 1.4, color: Palette.muted),
      ),
    ];
    // A tablet held sideways: the name on the left, the choice on the right
    // (D109), in the middle of its height.
    if (ScreenShape.of(context) == ScreenShape.sideways) {
      Widget half(List<Widget> children) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
              child: Row(
                children: [
                  half(hello),
                  const SizedBox(width: 56),
                  half(question),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              vertical: 24,
              horizontal: pageSide(context, phone: 20),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (box.maxHeight - 48).clamp(0, double.infinity),
                minWidth: double.infinity,
              ),
              // A little above the middle on a tall screen; scrolls when the
              // text is too big to fit.
              child: Align(
                alignment: const Alignment(0, -0.4),
                heightFactor: 1,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [...hello, const SizedBox(height: 36), ...question],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One language: a tap chooses it and goes straight on.
class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.language,
    required this.marked,
    required this.onTap,
  });

  final ContentLanguage language;
  final bool marked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final font = bodyFontFor(language);
    // Read aloud by a screen reader in its own language.
    final locale = Locale(language.name);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(
        color: marked ? Palette.saffron : Palette.outline,
        width: marked ? 2 : 1,
      ),
    );
    return Semantics(
      button: true,
      child: Material(
        color: Palette.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        languageNames[language]!,
                        locale: locale,
                        style: TextStyle(
                          fontFamily: font,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                          color: Palette.textBright,
                        ),
                      ),
                      Text(
                        _invite[language]!,
                        locale: locale,
                        style: TextStyle(
                          fontFamily: font,
                          fontSize: 16,
                          height: 1.35,
                          color: Palette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.chevron_right, size: 28, color: Palette.teal),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
