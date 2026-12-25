import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/language_picker.dart';
import '../widgets/screen_shape.dart';

/// First launch: one question, two big choices. Changeable later in Settings.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final hello = [
      Text(
        l10n.appName,
        style: TextStyle(
          fontFamily: titleFont,
          fontFamilyFallback: titleFallback,
          fontSize: 32,
          color: Palette.saffron,
          height: 1.2,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        l10n.promiseLine,
        style: TextStyle(fontSize: 15, color: Palette.muted),
      ),
      const SizedBox(height: 20),
      const LanguagePicker(),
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
      _Choice(
        title: l10n.welcomeSimpleTitle,
        body: l10n.welcomeSimpleBody,
        icon: Icons.text_fields,
        big: true,
        onTap: () => state.mode = AppMode.simple,
      ),
      const SizedBox(height: 14),
      _Choice(
        title: l10n.welcomeFullTitle,
        body: l10n.welcomeFullBody,
        icon: Icons.auto_stories_outlined,
        onTap: () => state.mode = AppMode.full,
      ),
      const SizedBox(height: 16),
      // One muted line: teal means tappable (D23), and a button here
      // would repeat the Simple card above (D80, review M14).
      Text(
        '${l10n.welcomeNotSure} ${l10n.welcomeChangeLater}',
        key: const ValueKey('welcome-not-sure'),
        style: TextStyle(fontSize: 15, height: 1.4, color: Palette.muted),
      ),
    ];
    // A tablet held sideways: language on the left, the choice on the right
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
        child: ListView(
          padding: EdgeInsets.symmetric(
            vertical: 24,
            horizontal: pageSide(context, phone: 20),
          ),
          children: [...hello, const SizedBox(height: 24), ...question],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.body,
    required this.icon,
    required this.onTap,
    this.big = false,
  });

  final String title, body;
  final IconData icon;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: big ? Palette.saffron : Palette.teal, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(
                icon,
                size: big ? 44 : 36,
                color: big ? Palette.saffron : Palette.teal,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: big ? 26 : 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: big ? 19 : 16,
                        height: 1.35,
                        color: Palette.text,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
