import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/l10n_ext.dart';

/// "About the texts" (D21): where every text comes from, in plain words.
/// File paths and build details stay in data/SOURCES.md, not in the app.
class AboutTextsScreen extends StatelessWidget {
  const AboutTextsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget item(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Palette.saffron,
            ),
          ),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 16, height: 1.45)),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTexts)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          item(l10n.aboutSanskritTitle, l10n.aboutSanskritBody),
          item(l10n.aboutOursTitle, l10n.aboutOursBody),
          item(l10n.aboutClassicTitle, l10n.aboutClassicBody),
          item(l10n.aboutPicturesTitle, l10n.aboutPicturesBody),
          // Voices and their licences (D31, D39, D40).
          item(l10n.aboutAudioTitle, l10n.aboutAudioBody),
          const Divider(),
          const SizedBox(height: 12),
          Text(
            l10n.promiseLine,
            style: TextStyle(fontSize: 15, height: 1.4, color: Palette.muted),
          ),
        ],
      ),
    );
  }
}
