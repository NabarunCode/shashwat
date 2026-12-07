import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/language_picker.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.settingsMode,
            style: const TextStyle(fontSize: 15, color: Palette.muted),
          ),
          const SizedBox(height: 8),
          SegmentedButton<AppMode>(
            segments: [
              ButtonSegment(
                value: AppMode.simple,
                label: Text(l10n.welcomeSimpleTitle),
              ),
              ButtonSegment(
                value: AppMode.full,
                label: Text(l10n.welcomeFullTitle),
              ),
            ],
            selected: {state.mode ?? AppMode.full},
            onSelectionChanged: (s) {
              state.mode = s.first;
              Navigator.of(context).popUntil((r) => r.isFirst);
            },
          ),
          const SizedBox(height: 24),
          const LanguagePicker(showPhoneOption: true),
          if (kDebugMode) ...[
            const SizedBox(height: 24),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.revealAll),
              subtitle: Text(
                l10n.revealAllHint,
                style: const TextStyle(color: Palette.muted),
              ),
              value: state.revealAll,
              onChanged: (v) => state.revealAll = v,
            ),
          ],
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          Text(
            l10n.promiseLine,
            style: const TextStyle(fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.sourcesTitle,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Palette.saffron,
            ),
          ),
          const SizedBox(height: 6),
          for (final s in library.sources)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${s.title}: ${s.licence}',
                style: const TextStyle(fontSize: 14, color: Palette.muted),
              ),
            ),
          if (library.isSample)
            Text(
              l10n.sampleNotice,
              style: const TextStyle(fontSize: 13, color: Palette.muted),
            ),
        ],
      ),
    );
  }
}
