import 'package:material_ui/material_ui.dart';

import '../widgets/info_section.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/screen_shape.dart';

/// The privacy policy, inside the app and readable offline. Google Play
/// asks for a policy link or text in the app itself, even when an app
/// collects nothing. The English text is the same as the hosted page
/// (store/privacy-policy.md; test/privacy_policy_test.dart compares them).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyTitle)),
      // Selectable, so any line can be copied.
      body: SelectionArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            pageSide(context),
            8,
            pageSide(context),
            24,
          ),
          children: [
            InfoSection(l10n.privacyIntroTitle, l10n.privacyIntroBody),
            InfoSection(l10n.privacyCollectTitle, l10n.privacyCollectBody),
            InfoSection(l10n.privacyPhoneTitle, l10n.privacyPhoneBody),
            InfoSection(l10n.privacyListenTitle, l10n.privacyListenBody),
            InfoSection(l10n.privacyUpdatesTitle, l10n.privacyUpdatesBody),
            InfoSection(l10n.privacyLinksTitle, l10n.privacyLinksBody),
            InfoSection(l10n.privacyReminderTitle, l10n.privacyReminderBody),
            InfoSection(l10n.privacyChildrenTitle, l10n.privacyChildrenBody),
            InfoSection(l10n.privacyChangesTitle, l10n.privacyChangesBody),
            InfoSection(l10n.privacyContactTitle, l10n.privacyContactBody),
          ],
        ),
      ),
    );
  }
}
