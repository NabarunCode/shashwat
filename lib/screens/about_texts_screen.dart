import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/info_section.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/screen_shape.dart';

/// "About the texts" (D21): where every text comes from, in plain words.
/// File paths and build details stay in data/SOURCES.md, not in the app.
class AboutTextsScreen extends StatelessWidget {
  const AboutTextsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTexts)),
      // Selectable, so any line can be copied (D89).
      body: SelectionArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            pageSide(context),
            8,
            pageSide(context),
            24,
          ),
          children: [
            InfoSection(l10n.aboutSanskritTitle, l10n.aboutSanskritBody),
            InfoSection(l10n.aboutOursTitle, l10n.aboutOursBody),
            InfoSection(l10n.aboutClassicTitle, l10n.aboutClassicBody),
            InfoSection(l10n.aboutPicturesTitle, l10n.aboutPicturesBody),
            // Voices and their licences (D31, D39, D40).
            InfoSection(l10n.aboutAudioTitle, l10n.aboutAudioBody),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              l10n.promiseLine,
              style: TextStyle(fontSize: 15, height: 1.4, color: Palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}
